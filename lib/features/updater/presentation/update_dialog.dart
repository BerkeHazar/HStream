import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../app/providers.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/platform/native_bridge.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/theme/hstream_theme.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/update_service.dart';

/// Yeni sürüm bulunduğunda açılan güncelleme penceresi.
///
/// İndirme, SHA-256 doğrulaması ve sistem yükleyicisine devretme akışı
/// Hakkında ekranıyla aynıdır; fark yalnızca sunumdur.
Future<void> showUpdateDialog(BuildContext context, UpdateInfo info) {
  return showDialog<void>(
    context: context,
    barrierColor: hstreamBarrierColor(context),
    builder: (dialogContext) => _UpdateDialog(info: info),
  );
}

class _UpdateDialog extends ConsumerStatefulWidget {
  const _UpdateDialog({required this.info});

  final UpdateInfo info;

  @override
  ConsumerState<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<_UpdateDialog> {
  bool _downloading = false;
  bool _cancelled = false;
  int _percent = 0;
  String? _apkPath;
  String? _apkSha256;
  bool _installing = false;
  String? _errorText;

  @override
  void dispose() {
    _cancelled = true;
    super.dispose();
  }

  Future<void> _download() async {
    if (_downloading || _installing) return;
    final info = widget.info;
    final l = AppLocalizations.of(context);
    setState(() {
      _downloading = true;
      _percent = 0;
      _errorText = null;
    });
    try {
      final temp = await getTemporaryDirectory();
      final dir = Directory(p.join(temp.path, 'updates'));
      if (!await dir.exists()) await dir.create(recursive: true);
      final target = p.join(dir.path, 'HStream-${info.version}.apk');
      final digest = await ref
          .read(updateServiceProvider)
          .downloadApk(
            info,
            targetPath: target,
            isCancelled: () => _cancelled,
            onProgress: (received, total) {
              if (!mounted || total <= 0) return;
              final value = ((received / total) * 100).clamp(0, 100).toInt();
              if (value != _percent) setState(() => _percent = value);
            },
          );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _apkPath = target;
        _apkSha256 = digest;
      });
    } on UpdateException catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _errorText = switch (error.kind) {
          UpdateErrorKind.verify => l.updateVerifyFailed,
          UpdateErrorKind.cancelled => null,
          _ => l.updateDownloadFailed,
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _errorText = l.updateDownloadFailed;
      });
    }
  }

  Future<void> _install() async {
    final path = _apkPath;
    if (path == null || _installing) return;
    final l = AppLocalizations.of(context);
    setState(() => _installing = true);
    try {
      final allowed = await HStreamNative.canInstallPackages();
      if (!allowed) {
        await HStreamNative.openInstallSettings();
        if (!mounted) return;
        showHStreamSnack(context, l.updatePermissionNeeded);
        return;
      }
      final outcome = await HStreamNative.installApk(
        path: path,
        expectedSha256: _apkSha256,
      );
      if (!mounted) return;
      final message = switch (outcome) {
        InstallOutcome.started => l.updateInstallStarted,
        InstallOutcome.permissionRequired => l.updatePermissionNeeded,
        InstallOutcome.verifyFailed => l.updateVerifyFailed,
        InstallOutcome.invalidFile => l.updateVerifyFailed,
        InstallOutcome.error => l.updateInstallBlocked,
      };
      showHStreamSnack(context, message);
    } catch (_) {
      if (mounted) showHStreamSnack(context, l.updateInstallBlocked);
    } finally {
      if (mounted) setState(() => _installing = false);
    }
  }

  void _dismiss() {
    _cancelled = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final info = widget.info;
    final notes = info.notes.trim();
    final ready = _apkPath != null;
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      backgroundColor: c.surface,
      surfaceTintColor: hstreamTransparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HStreamTokens.radiusSheet),
        side: BorderSide(color: c.border, width: 1),
      ),
      title: Row(
        children: [
          Icon(Symbols.system_update_alt_rounded, size: 22, color: c.accent),
          const SizedBox(width: 10),
          Expanded(child: Text(l.updateTitle, style: text.titleLarge)),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.updateAvailable(info.version),
              style: text.titleSmall?.copyWith(
                color: c.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                l.updateNotes,
                style: text.labelMedium?.copyWith(color: c.muted),
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: Text(
                    notes,
                    style: text.bodyMedium?.copyWith(
                      color: c.text,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
            if (ready) ...[
              const SizedBox(height: 12),
              Text(
                l.updateReady,
                style: text.bodyMedium?.copyWith(color: c.accent),
              ),
            ],
            if (_downloading) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: _percent / 100,
                  minHeight: 4,
                  backgroundColor: c.track,
                  color: c.accent,
                ),
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: text.bodySmall?.copyWith(color: c.muted),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: HStreamButton(
                    label: l.updateLater,
                    variant: HStreamButtonVariant.secondary,
                    expand: true,
                    onPressed: _dismiss,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ready
                      ? HStreamButton(
                          label: _installing
                              ? l.updateInstalling
                              : l.updateInstall,
                          icon: _installing
                              ? null
                              : Symbols.install_mobile_rounded,
                          busy: _installing,
                          expand: true,
                          onPressed: _installing
                              ? null
                              : () => unawaited(_install()),
                        )
                      : HStreamButton(
                          label: _downloading
                              ? l.updateDownloading(_percent)
                              : l.updateDownload,
                          icon: _downloading ? null : Symbols.download_rounded,
                          busy: _downloading,
                          expand: true,
                          onPressed: _downloading
                              ? null
                              : () => unawaited(_download()),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: const [],
    );
  }
}
