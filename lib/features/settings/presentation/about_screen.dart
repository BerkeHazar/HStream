import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../app/providers.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/platform/native_bridge.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_logo.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../updater/data/update_service.dart';

/// Hakkında ekranı: sürüm, sürüm notları ve GitHub Releases güncellemeleri.
///
/// Güncelleme denetimi yalnızca kullanıcı istediğinde yapılır. İndirilen APK
/// SHA-256 ile doğrulanır ve sistem yükleyicisiyle kurulur.
class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  String _version = '';

  bool _checking = false;
  bool _upToDate = false;
  String? _errorText;
  UpdateInfo? _info;

  bool _downloading = false;
  int _percent = 0;
  String? _apkPath;
  String? _apkSha256;
  bool _installing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadVersion());
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (_) {
      // Sürüm okunamazsa güncelleme denetimi devre dışı kalır.
    }
  }

  Future<void> _check() async {
    if (_checking || _downloading || _installing || _version.isEmpty) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _checking = true;
      _upToDate = false;
      _errorText = null;
      _info = null;
      _apkPath = null;
      _apkSha256 = null;
    });
    try {
      final info = await ref
          .read(updateServiceProvider)
          .checkForUpdate(_version);
      if (!mounted) return;
      setState(() {
        _checking = false;
        _info = info;
        _upToDate = info == null;
      });
    } on UpdateException catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _errorText = error.kind == UpdateErrorKind.network
            ? l.updateNetworkError
            : l.updateFailed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _errorText = l.updateFailed;
      });
    }
  }

  Future<void> _download() async {
    final info = _info;
    if (info == null || _downloading || _installing) return;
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final info = _info;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: l.aboutSection,
              showBack: true,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),
                        const Center(
                          child: HStreamLogo(
                            markSize: 64,
                            wordmarkSize: 36,
                            axis: Axis.vertical,
                            gap: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: HStreamMonoText(
                            l.versionLabel(_version.isEmpty ? '—' : _version),
                            fontSize: 12,
                            color: c.muted,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _InfoCard(
                          icon: Icons.new_releases_outlined,
                          title: l.releaseNotesTitle,
                          child: Text(
                            l.releaseNotesBody,
                            style: text.bodyMedium?.copyWith(
                              color: c.muted,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _InfoCard(
                          icon: Icons.system_update_alt,
                          title: l.updateTitle,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_checking)
                                Row(
                                  children: [
                                    const HStreamLoaderSpinner(size: 22),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        l.updateChecking,
                                        style: text.bodyMedium?.copyWith(
                                          color: c.muted,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              else if (_upToDate)
                                Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline,
                                      size: 20,
                                      color: c.accent,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        l.updateUpToDate,
                                        style: text.bodyMedium,
                                      ),
                                    ),
                                  ],
                                )
                              else if (info != null) ...[
                                Text(
                                  l.updateAvailable(info.version),
                                  style: text.titleMedium,
                                ),
                                if (info.notes.trim().isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    l.updateNotes,
                                    style: text.labelMedium?.copyWith(
                                      color: c.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxHeight: 220,
                                    ),
                                    child: SingleChildScrollView(
                                      child: Text(
                                        info.notes.trim(),
                                        style: text.bodyMedium?.copyWith(
                                          color: c.text,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                if (_apkPath != null) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    l.updateReady,
                                    style: text.bodyMedium?.copyWith(
                                      color: c.accent,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (_apkPath == null)
                                      HStreamButton(
                                        label: _downloading
                                            ? l.updateDownloading(_percent)
                                            : l.updateDownload,
                                        icon: _downloading
                                            ? null
                                            : Icons.download_outlined,
                                        busy: _downloading,
                                        onPressed: _downloading
                                            ? null
                                            : () => unawaited(_download()),
                                      )
                                    else
                                      HStreamButton(
                                        label: _installing
                                            ? l.updateInstalling
                                            : l.updateInstall,
                                        icon: _installing
                                            ? null
                                            : Icons.install_mobile_outlined,
                                        busy: _installing,
                                        onPressed: _installing
                                            ? null
                                            : () => unawaited(_install()),
                                      ),
                                  ],
                                ),
                                if (_downloading) ...[
                                  const SizedBox(height: 10),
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
                              ],
                              if (_errorText != null) ...[
                                if (info != null ||
                                    _upToDate ||
                                    _checking) ...[
                                  const SizedBox(height: 10),
                                ],
                                Text(
                                  _errorText!,
                                  style: text.bodySmall?.copyWith(
                                    color: c.muted,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: HStreamButton(
                                  label: l.checkUpdates,
                                  icon: Icons.refresh,
                                  variant: HStreamButtonVariant.secondary,
                                  busy: _checking,
                                  onPressed: _checking ||
                                          _downloading ||
                                          _installing
                                      ? null
                                      : () => unawaited(_check()),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _InfoCard(
                          icon: Icons.description_outlined,
                          title: l.licenses,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: HStreamButton(
                              label: l.licenses,
                              icon: Icons.open_in_new,
                              variant: HStreamButtonVariant.secondary,
                              onPressed: () => showLicensePage(
                                context: context,
                                applicationName: 'HStream',
                                applicationVersion: _version,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Başlıklı, düz yüzeyli bilgi kartı.
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
        border: Border.all(color: c.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: c.text),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: text.titleMedium)),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
