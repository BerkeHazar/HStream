import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../player/presentation/playback_launcher.dart';
import 'downloads_providers.dart';

/// İndirilenler sayfası: devam eden, tamamlanan ve başarısız indirmeler.
///
/// Devam eden indirmeler yüzde ve ilerleme çubuğuyla listelenir; iptal,
/// yeniden deneme ve silme işlemleri buradan yapılır.
class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  int _percent(Download download) {
    final total = download.totalBytes;
    if (total <= 0) return 0;
    return ((download.downloadedBytes / total) * 100).clamp(0, 100).round();
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    DownloadItem entry,
  ) async {
    await ref
        .read(downloadServiceProvider)
        .cancel(entry.download.profileId, entry.download.mediaId);
  }

  Future<void> _retry(
    BuildContext context,
    WidgetRef ref,
    DownloadItem entry,
  ) async {
    final l = AppLocalizations.of(context);
    await ref
        .read(downloadServiceProvider)
        .enqueue(profileId: entry.download.profileId, item: entry.item);
    if (context.mounted) showHStreamSnack(context, l.downloadStarted);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    DownloadItem entry,
  ) async {
    final l = AppLocalizations.of(context);
    final ok = await showHStreamConfirmDialog(
      context,
      title: l.deleteDownload,
      message: entry.item.name,
      confirmLabel: l.delete,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!ok) return;
    await ref
        .read(downloadServiceProvider)
        .delete(entry.download.profileId, entry.download.mediaId);
    if (context.mounted) showHStreamSnack(context, l.downloadDeleted);
  }

  void _play(BuildContext context, WidgetRef ref, DownloadItem entry) {
    if (entry.download.status == DownloadStatus.completed) {
      unawaited(launchSingleItem(context, ref, item: entry.item));
    } else if (entry.download.status == DownloadStatus.failed ||
        entry.download.status == DownloadStatus.cancelled) {
      unawaited(_retry(context, ref, entry));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final async = ref.watch(downloadItemsProvider);
    final items = async.value ?? const <DownloadItem>[];

    final active = [
      for (final entry in items)
        if (entry.download.status == DownloadStatus.downloading ||
            entry.download.status == DownloadStatus.queued)
          entry,
    ];
    final completed = [
      for (final entry in items)
        if (entry.download.status == DownloadStatus.completed) entry,
    ];
    final other = [
      for (final entry in items)
        if (entry.download.status == DownloadStatus.failed ||
            entry.download.status == DownloadStatus.cancelled)
          entry,
    ];

    final Widget body;
    if (async.isLoading && !async.hasValue) {
      body = const Center(child: HStreamLoadingView());
    } else if (async.hasError && !async.hasValue) {
      body = HStreamErrorView(
        title: l.errorGeneric,
        message: l.errorNetwork,
        onRetry: () => ref.invalidate(downloadItemsProvider),
        retryLabel: l.retry,
      );
    } else if (items.isEmpty) {
      body = HStreamEmptyState(
        icon: Symbols.download_rounded,
        title: l.downloadEmptyTitle,
        message: l.downloadEmptyMessage,
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          if (active.isNotEmpty) ...[
            _SectionTitle(
              label: l.activeDownloads,
              icon: Symbols.downloading_rounded,
            ),
            for (final entry in active)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DownloadTile(
                  entry: entry,
                  percent: _percent(entry.download),
                  active: true,
                  onTap: null,
                  onRetry: null,
                  onCancel: () => unawaited(_cancel(context, ref, entry)),
                  onDelete: null,
                ),
              ),
          ],
          if (other.isNotEmpty) ...[
            if (active.isNotEmpty) const SizedBox(height: 14),
            _SectionTitle(label: l.otherDownloads, icon: Symbols.error_rounded),
            for (final entry in other)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DownloadTile(
                  entry: entry,
                  percent: null,
                  active: false,
                  onTap: () => _play(context, ref, entry),
                  onRetry: () => unawaited(_retry(context, ref, entry)),
                  onCancel: null,
                  onDelete: () => unawaited(_delete(context, ref, entry)),
                ),
              ),
          ],
          if (completed.isNotEmpty) ...[
            if (active.isNotEmpty || other.isNotEmpty)
              const SizedBox(height: 14),
            _SectionTitle(
              label: l.completedDownloads,
              icon: Symbols.download_done_rounded,
            ),
            for (final entry in completed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DownloadTile(
                  entry: entry,
                  percent: 100,
                  active: false,
                  onTap: () => _play(context, ref, entry),
                  onRetry: null,
                  onCancel: null,
                  onDelete: () => unawaited(_delete(context, ref, entry)),
                ),
              ),
          ],
        ],
      );
    }

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: l.downloads,
              showBack: true,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: body,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: c.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: c.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadTile extends StatelessWidget {
  const _DownloadTile({
    required this.entry,
    required this.percent,
    required this.active,
    required this.onTap,
    required this.onRetry,
    required this.onCancel,
    required this.onDelete,
  });

  final DownloadItem entry;
  final int? percent;
  final bool active;
  final VoidCallback? onTap;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  String _statusText(AppLocalizations l, Download download, int? percent) =>
      switch (download.status) {
        DownloadStatus.completed => l.downloaded,
        DownloadStatus.downloading => l.downloading(percent ?? 0),
        DownloadStatus.queued => l.downloadQueued,
        DownloadStatus.failed || DownloadStatus.cancelled => l.downloadFailed,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    final download = entry.download;
    final item = entry.item;
    final completed = download.status == DownloadStatus.completed;
    final total = download.totalBytes;
    final ratio = total > 0
        ? (download.downloadedBytes / total).clamp(0.0, 1.0)
        : null;
    final statusText = _statusText(l, download, percent);
    return HStreamFocusCard(
      onTap: onTap,
      canRequestFocus: onTap != null,
      padding: const EdgeInsets.all(10),
      borderRadius: HStreamTokens.radiusCard,
      backgroundColor: c.surface,
      semanticLabel: item.name,
      child: Row(
        children: [
          HStreamNetworkImage(
            url: item.logo,
            width: 72,
            height: 48,
            fit: BoxFit.cover,
            cacheWidth: 200,
            borderRadius: BorderRadius.circular(6),
            fallbackIcon: item.kind == MediaKind.episode
                ? Symbols.play_circle_rounded
                : Symbols.movie_rounded,
            fallbackIconSize: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyLarge?.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: completed ? c.accent : c.muted,
                        ),
                      ),
                    ),
                    if (active && percent != null)
                      HStreamMonoText('%$percent', fontSize: 12, color: c.text),
                  ],
                ),
                if (active) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 4,
                      backgroundColor: c.track,
                      color: c.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (active && onCancel != null)
            HStreamIconButton(
              icon: Symbols.close_rounded,
              tooltip: l.cancel,
              onPressed: onCancel,
            )
          else if (completed) ...[
            HStreamIconButton(
              icon: Symbols.play_arrow_rounded,
              tooltip: l.play,
              filled: true,
              onPressed: onTap,
            ),
            const SizedBox(width: 4),
            if (onDelete != null)
              HStreamIconButton(
                icon: Symbols.delete_rounded,
                tooltip: l.deleteDownload,
                color: c.muted,
                onPressed: onDelete,
              ),
          ] else ...[
            if (onRetry != null)
              HStreamIconButton(
                icon: Symbols.refresh_rounded,
                tooltip: l.retry,
                onPressed: onRetry,
              ),
            const SizedBox(width: 4),
            if (onDelete != null)
              HStreamIconButton(
                icon: Symbols.delete_rounded,
                tooltip: l.deleteDownload,
                color: c.muted,
                onPressed: onDelete,
              ),
          ],
        ],
      ),
    );
  }
}
