import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_preferences.dart';
import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/utils/duration_format.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_logo.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../catalog/presentation/widgets/catalog_widgets.dart';
import '../../catalog/presentation/widgets/movie_details_sheet.dart';
import '../../downloads/presentation/downloads_providers.dart';
import '../../player/presentation/playback_launcher.dart';
import '../../profiles/presentation/profile_switcher.dart';

/// Ana sayfa: film ve dizi rafları, devam eden içerikler, son kanallar,
/// favoriler ve hızlı erişim.
///
/// Çevrimdışı açılışta tüm listeler önbellekteki veritabanından anında gelir.
/// Geniş ekranda (tablet yatay / TV) içerik iki sütuna ayrılır.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    final profileId = ref.watch(activeProfileIdProvider);
    final profile = ref.watch(activeProfileProvider);
    final sourcesAsync = profileId == null
        ? null
        : ref.watch(sourcesStreamProvider(profileId));
    final sources = sourcesAsync?.value;
    final hasNoSources =
        sourcesAsync != null &&
        sourcesAsync.hasValue &&
        (sources == null || sources.isEmpty);

    if (profileId == null) {
      return const ColoredBox(
        color: Colors.transparent,
        child: Center(child: HStreamLoadingView()),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final pad = width >= HStreamTokens.tabletBreakpoint ? 20.0 : 16.0;
    final twoColumn = width >= 900;

    return ColoredBox(
      color: c.background,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 14, pad, 6),
                child: Row(
                  children: [
                    const HStreamLogo(markSize: 19, wordmarkSize: 14, gap: 6),
                    const Spacer(),
                    HStreamIconButton(
                      icon: Icons.download_outlined,
                      tooltip: l.downloads,
                      onPressed: () => unawaited(context.push('/downloads')),
                    ),
                    const SizedBox(width: 4),
                    HStreamIconButton(
                      icon: Icons.search,
                      tooltip: l.search,
                      onPressed: () => context.go('/search'),
                    ),
                    const SizedBox(width: 4),
                    if (profile != null)
                      HStreamFocusCard(
                        onTap: () => unawaited(
                          showProfileSwitcher(context, ref),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        borderRadius: HStreamTokens.radiusButton,
                        backgroundColor: c.surface,
                        semanticLabel: l.switchProfile,
                        // Başlıktaki tüm düğmelerle aynı 44 px yükseklik.
                        child: SizedBox(
                          height: 44,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.person_outline,
                                size: 18,
                                color: c.muted,
                              ),
                              const SizedBox(width: 6),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: width < 390 ? 64 : 132,
                                ),
                                child: Text(
                                  profile.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelLarge
                                      ?.copyWith(color: c.text),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.expand_more,
                                size: 18,
                                color: c.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (sources == null && !hasNoSources)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: HStreamLoadingView(),
              )
            else if (hasNoSources)
              SliverFillRemaining(
                hasScrollBody: false,
                child: HStreamEmptyState(
                  icon: Icons.playlist_add,
                  title: l.noSourcesTitle,
                  message: l.noSourcesMessage,
                  action: HStreamButton(
                    label: l.addSource,
                    icon: Icons.add,
                    onPressed: () => unawaited(
                      context.push('/settings/sources/add'),
                    ),
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: _buildContent(
                  context,
                  ref,
                  l,
                  profileId,
                  pad: pad,
                  twoColumn: twoColumn,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    int profileId, {
    required double pad,
    required bool twoColumn,
  }) {
    final continueItems =
        ref.watch(continueWatchingProvider).value ?? const <MediaItem>[];
    final historyById =
        ref.watch(continueProgressProvider).value ??
        const <int, HistoryEntry>{};
    final downloadItems =
        ref.watch(downloadItemsProvider).value ?? const <DownloadItem>[];
    final recent =
        ref.watch(recentChannelsProvider).value ?? const <MediaItem>[];
    final favorites =
        ref.watch(favoriteMediaProvider).value ?? const <MediaItem>[];
    final quickAccess = ref.watch(settingsControllerProvider).quickAccess;
    final movies =
        ref.watch(homeMoviesProvider).value ?? const <MediaItem>[];
    final series =
        ref.watch(homeSeriesProvider).value ?? const <MediaItem>[];
    final hidden = ref.watch(hiddenCategoryIdsProvider);
    bool visible(MediaItem item) =>
        item.categoryId == null || !hidden.contains(item.categoryId);

    final continueVisible = continueItems.where(visible).toList();
    final recentVisible = recent.where(visible).toList();
    final movieVisible = movies.where(visible).toList();
    final seriesVisible = series.where(visible).toList();
    final favoriteVisible = favorites.where(visible).toList();
    final favoriteMovies = favoriteVisible
        .where((m) => m.kind != MediaKind.live)
        .toList();
    final favoriteChannels = favoriteVisible
        .where((m) => m.kind == MediaKind.live)
        .toList();

    final left = <Widget>[
      if (downloadItems.isNotEmpty) ...[
        HStreamSectionHeader(
          title: l.downloads,
          icon: Icons.download_outlined,
          padding: EdgeInsets.fromLTRB(pad, 18, pad, 10),
        ),
        _DownloadRow(
          items: downloadItems,
          horizontalPadding: pad,
          onTap: (entry) => unawaited(_openDownload(context, ref, entry)),
          onDelete: (entry) =>
              unawaited(_deleteDownload(context, ref, entry)),
        ),
      ],
      if (continueVisible.isNotEmpty) ...[
        HStreamSectionHeader(
          title: l.continueWatching,
          icon: Icons.play_circle_outline,
          padding: EdgeInsets.fromLTRB(pad, 18, pad, 10),
        ),
        _PosterRow(
          items: continueVisible,
          historyById: historyById,
          horizontalPadding: pad,
          onTap: (item) => unawaited(
            launchSingleItem(context, ref, item: item),
          ),
          onLongPress: (item) =>
              unawaited(_removeHistory(context, ref, item)),
        ),
      ],
      if (movieVisible.isNotEmpty) ...[
        HStreamSectionHeader(
          title: l.summaryMovies,
          icon: Icons.movie_outlined,
          actionLabel: l.seeAll,
          onAction: () => context.go('/movies'),
          padding: EdgeInsets.fromLTRB(pad, 18, pad, 10),
        ),
        _PosterRow(
          items: movieVisible,
          horizontalPadding: pad,
          onTap: (item) => _openMedia(context, ref, item),
        ),
      ],
      if (seriesVisible.isNotEmpty) ...[
        HStreamSectionHeader(
          title: l.summarySeries,
          icon: Icons.video_library_outlined,
          actionLabel: l.seeAll,
          onAction: () => context.go('/series'),
          padding: EdgeInsets.fromLTRB(pad, 18, pad, 10),
        ),
        _PosterRow(
          items: seriesVisible,
          horizontalPadding: pad,
          onTap: (item) => _openMedia(context, ref, item),
        ),
      ],
    ];

    final right = <Widget>[
      if (recentVisible.isNotEmpty) ...[
        HStreamSectionHeader(
          title: l.recentChannels,
          icon: Icons.history,
          padding: EdgeInsets.fromLTRB(pad, 18, pad, 10),
        ),
        _ChannelRow(
          items: recentVisible,
          horizontalPadding: pad,
          onTap: (index) => unawaited(
            launchPlayer(context, ref, items: recentVisible, index: index),
          ),
          onLongPress: (index) => unawaited(
            _removeHistory(context, ref, recentVisible[index]),
          ),
        ),
      ],
      if (favoriteVisible.isNotEmpty) ...[
        HStreamSectionHeader(
          title: l.allFavorites,
          icon: Icons.favorite_border,
          padding: EdgeInsets.fromLTRB(pad, 18, pad, 10),
        ),
        if (favoriteMovies.isNotEmpty)
          _PosterRow(
            items: favoriteMovies,
            horizontalPadding: pad,
            onTap: (item) => _openMedia(context, ref, item),
          ),
        if (favoriteChannels.isNotEmpty) ...[
          if (favoriteMovies.isNotEmpty)
            const SizedBox(height: 4),
          _ChannelRow(
            items: favoriteChannels,
            horizontalPadding: pad,
            onTap: (index) => unawaited(
              launchPlayer(
                context,
                ref,
                items: favoriteChannels,
                index: index,
              ),
            ),
          ),
        ],
      ],
      if (quickAccess.isNotEmpty) ...[
        HStreamSectionHeader(
          title: l.quickAccess,
          icon: Icons.bolt_outlined,
          padding: EdgeInsets.fromLTRB(pad, 18, pad, 10),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 10.0;
              final width = constraints.maxWidth;
              final columns = width >= 560 ? 3 : (width >= 250 ? 2 : 1);
              final cardWidth =
                  (width - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final item in quickAccess)
                    SizedBox(
                      width: cardWidth,
                      child: _QuickAccessCard(
                        icon: _quickIcon(item),
                        label: _quickLabel(l, item),
                        onTap: () => _openQuick(context, item),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    ];

    if (twoColumn && left.isNotEmpty && right.isNotEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: left,
                ),
              ),
              const SizedBox(width: 28),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: right,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [...left, ...right],
    );
  }

  IconData _quickIcon(QuickAccessItem item) => switch (item) {
    QuickAccessItem.guide => Icons.calendar_view_week_outlined,
    QuickAccessItem.search => Icons.search,
    QuickAccessItem.downloads => Icons.download_outlined,
    QuickAccessItem.live => Icons.live_tv_outlined,
    QuickAccessItem.movies => Icons.movie_outlined,
    QuickAccessItem.series => Icons.video_library_outlined,
  };

  String _quickLabel(AppLocalizations l, QuickAccessItem item) =>
      switch (item) {
        QuickAccessItem.guide => l.navGuide,
        QuickAccessItem.search => l.navSearch,
        QuickAccessItem.downloads => l.downloads,
        QuickAccessItem.live => l.navLive,
        QuickAccessItem.movies => l.navMovies,
        QuickAccessItem.series => l.navSeries,
      };

  void _openQuick(BuildContext context, QuickAccessItem item) {
    switch (item) {
      case QuickAccessItem.guide:
        context.go('/epg');
      case QuickAccessItem.search:
        context.go('/search');
      case QuickAccessItem.downloads:
        unawaited(context.push('/downloads'));
      case QuickAccessItem.live:
        context.go('/live');
      case QuickAccessItem.movies:
        context.go('/movies');
      case QuickAccessItem.series:
        context.go('/series');
    }
  }

  /// Bir içeriği izleme geçmişinden / son izlenenlerden kaldırır.
  Future<void> _removeHistory(
    BuildContext context,
    WidgetRef ref,
    MediaItem item,
  ) async {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final l = AppLocalizations.of(context);
    final ok = await showHStreamConfirmDialog(
      context,
      title: l.removeRecentTitle,
      message: l.removeRecentMessage,
      confirmLabel: l.removeRecent,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!ok) return;
    await ref
        .read(catalogRepositoryProvider)
        .deleteHistoryEntry(profileId, item.id);
    if (context.mounted) showHStreamSnack(context, l.removedFromRecents);
  }

  void _openMedia(BuildContext context, WidgetRef ref, MediaItem item) {
    switch (item.kind) {
      case MediaKind.movie || MediaKind.episode:
        unawaited(showMovieDetailsSheet(context, ref, item));
      case MediaKind.series:
        unawaited(context.push('/series/${item.id}'));
      case MediaKind.live:
        unawaited(launchSingleItem(context, ref, item: item));
    }
  }

  /// İndirilen içerik: tamamlandıysa oynat, başarısızsa yeniden dene.
  Future<void> _openDownload(
    BuildContext context,
    WidgetRef ref,
    DownloadItem entry,
  ) async {
    final status = entry.download.status;
    if (status == DownloadStatus.completed) {
      await launchSingleItem(context, ref, item: entry.item);
      return;
    }
    if (status == DownloadStatus.failed ||
        status == DownloadStatus.cancelled) {
      final profileId = ref.read(activeProfileIdProvider);
      if (profileId != null) {
        await ref
            .read(downloadServiceProvider)
            .enqueue(profileId: profileId, item: entry.item);
      }
    }
  }

  Future<void> _deleteDownload(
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
}

/// Yatay poster şeridi (film / dizi).
class _PosterRow extends StatelessWidget {
  const _PosterRow({
    required this.items,
    required this.onTap,
    this.onLongPress,
    this.historyById,
    this.horizontalPadding = 16,
  });

  final List<MediaItem> items;
  final ValueChanged<MediaItem> onTap;
  final ValueChanged<MediaItem>? onLongPress;

  /// Devam eden içeriklerin geçmiş kayıtları (kalınan dakika için).
  final Map<int, HistoryEntry>? historyById;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    const cardWidth = 126.0;
    return SizedBox(
      height: 246,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          6,
          horizontalPadding,
          4,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          final entry = historyById?[item.id];
          double? ratio;
          String? footer;
          if (entry != null && entry.positionMs > 0) {
            if (entry.durationMs > 0) {
              ratio = (entry.positionMs / entry.durationMs).clamp(0.0, 1.0);
            }
            footer = formatClock(Duration(milliseconds: entry.positionMs));
          }
          return SizedBox(
            width: cardWidth,
            child: RepaintBoundary(
              child: HStreamPosterCard(
                item: item,
                progress: ratio,
                footerLabel: footer,
                onTap: () => onTap(item),
                onLongPress: onLongPress == null
                    ? null
                    : () => onLongPress!(item),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Yatay indirilen içerik şeridi.
class _DownloadRow extends StatelessWidget {
  const _DownloadRow({
    required this.items,
    required this.onTap,
    required this.onDelete,
    this.horizontalPadding = 16,
  });

  final List<DownloadItem> items;
  final ValueChanged<DownloadItem> onTap;
  final ValueChanged<DownloadItem> onDelete;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          6,
          horizontalPadding,
          4,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final entry = items[index];
          return SizedBox(
            width: 132,
            child: RepaintBoundary(
              child: _DownloadCard(
                entry: entry,
                onTap: () => onTap(entry),
                onLongPress: () => onDelete(entry),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DownloadCard extends StatelessWidget {
  const _DownloadCard({
    required this.entry,
    required this.onTap,
    required this.onLongPress,
  });

  final DownloadItem entry;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  String _statusText(AppLocalizations l, Download download) {
    switch (download.status) {
      case DownloadStatus.completed:
        return l.downloaded;
      case DownloadStatus.downloading:
        final total = download.totalBytes;
        final percent = total > 0
            ? ((download.downloadedBytes / total) * 100)
                  .clamp(0, 100)
                  .round()
            : 0;
        return l.downloading(percent);
      case DownloadStatus.queued:
        return l.downloadQueued;
      case DownloadStatus.failed || DownloadStatus.cancelled:
        return l.downloadFailed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    final download = entry.download;
    final item = entry.item;
    final completed = download.status == DownloadStatus.completed;
    final active =
        download.status == DownloadStatus.downloading ||
        download.status == DownloadStatus.queued;
    final total = download.totalBytes;
    double? ratio;
    if (completed) {
      ratio = 1.0;
    } else if (active && total > 0) {
      ratio = (download.downloadedBytes / total).clamp(0.0, 1.0);
    }
    return HStreamFocusCard(
      onTap: onTap,
      onLongPress: onLongPress,
      padding: EdgeInsets.zero,
      borderRadius: HStreamTokens.radiusCard,
      backgroundColor: c.surface,
      semanticLabel: item.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                HStreamNetworkImage(
                  url: item.logo,
                  fit: BoxFit.cover,
                  cacheWidth: 320,
                  fallbackIcon: item.kind == MediaKind.episode
                      ? Icons.play_circle_outline
                      : Icons.movie_outlined,
                  fallbackIconSize: 28,
                ),
                if (ratio != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: SizedBox(
                          height: 3,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColoredBox(
                                color: c.text.withValues(alpha: 0.22),
                              ),
                              FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: ratio,
                                child: ColoredBox(color: c.accent),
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
          SizedBox(
            height: 72,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(
                          color: c.text,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      _statusText(l, download),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: completed ? c.accent : c.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Yatay kanal şeridi.
class _ChannelRow extends StatelessWidget {
  const _ChannelRow({
    required this.items,
    required this.onTap,
    this.onLongPress,
    this.horizontalPadding = 16,
  });

  final List<MediaItem> items;
  final ValueChanged<int> onTap;
  final ValueChanged<int>? onLongPress;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: 142,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          6,
          horizontalPadding,
          4,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          return SizedBox(
            width: 150,
            child: RepaintBoundary(
              child: HStreamFocusCard(
                onTap: () => onTap(index),
                onLongPress: onLongPress == null
                    ? null
                    : () => onLongPress!(index),
                padding: const EdgeInsets.all(8),
                borderRadius: HStreamTokens.radiusCard,
                backgroundColor: c.surface,
                semanticLabel: item.name,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: HStreamNetworkImage(
                        url: item.logo,
                        fit: BoxFit.contain,
                        cacheWidth: 200,
                        borderRadius: BorderRadius.circular(6),
                        fallbackIcon: Icons.live_tv_outlined,
                        fallbackIconSize: 22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium?.copyWith(
                              color: c.text,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (item.channelNumber != null)
                            HStreamMonoText(
                              '#${item.channelNumber}',
                              fontSize: 11,
                              color: c.muted,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Hızlı erişim kartı (TV rehberi / arama).
class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    return HStreamFocusCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      borderRadius: HStreamTokens.radiusCard,
      backgroundColor: c.surface,
      semanticLabel: label,
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.surfaceHigh,
                borderRadius: BorderRadius.circular(HStreamTokens.radiusButton),
                border: Border.all(color: c.border, width: 1),
              ),
              child: Icon(icon, size: 20, color: c.text),
            ),
            const SizedBox(width: 10),
            // Etiket her zaman tek satırda kalır; sığmazsa hafifçe küçülür.
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w500,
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
