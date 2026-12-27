import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/utils/duration_format.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../downloads/presentation/download_button.dart';
import '../../player/presentation/playback_launcher.dart';
import 'widgets/catalog_widgets.dart';

/// Seçili dizinin canlı kaydı.
final _seriesByIdProvider = StreamProvider.autoDispose.family<MediaItem?, int>(
  (ref, id) => ref.watch(catalogRepositoryProvider).watchMediaById(id),
);

/// Dizinin bölümleri. Önbellekte bölüm yoksa Xtream kaynağından çekilir.
final _seriesEpisodesProvider = FutureProvider.autoDispose
    .family<List<MediaItem>, int>((ref, seriesId) async {
      final repository = ref.watch(catalogRepositoryProvider);
      final series = await repository.getMediaById(seriesId);
      if (series == null) return const <MediaItem>[];
      final seriesRef = series.seriesRef ?? series.streamRef;
      if (seriesRef == null || seriesRef.isEmpty) return const <MediaItem>[];
      var episodes = await repository.getEpisodes(
        sourceId: series.sourceId,
        seriesRef: seriesRef,
      );
      final needsDetails =
          episodes.isEmpty ||
          (series.description == null || series.description!.trim().isEmpty);
      if (needsDetails) {
        // Xtream'de bölümler ve dizi açıklaması istek üzerine gelir; M3U
        // kaynaklarında 0 döner.
        await ref.read(syncServiceProvider).ensureSeriesEpisodes(seriesId);
        episodes = await repository.getEpisodes(
          sourceId: series.sourceId,
          seriesRef: seriesRef,
        );
      }
      return episodes;
    });

/// Dizi ayrıntı ekranı: tanıtım, sezon seçimi ve bölüm listesi.
class SeriesDetailScreen extends ConsumerStatefulWidget {
  const SeriesDetailScreen({super.key, required this.seriesId});

  final int seriesId;

  @override
  ConsumerState<SeriesDetailScreen> createState() => _SeriesDetailScreenState();
}

class _SeriesDetailScreenState extends ConsumerState<SeriesDetailScreen> {
  int? _selectedSeason;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final seriesValue = ref.watch(_seriesByIdProvider(widget.seriesId));
    final series = seriesValue.value;
    final profileId = ref.watch(activeProfileIdProvider);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: l.typeSeries,
              showBack: true,
              onBack: () => Navigator.of(context).maybePop(),
              actions: [
                if (series != null && profileId != null)
                  _FavoriteButton(profileId: profileId, mediaId: series.id),
              ],
            ),
            Expanded(
              child: seriesValue.when(
                loading: () => const Center(child: HStreamLoadingView()),
                error: (_, _) => Center(
                  child: HStreamEmptyState(
                    icon: Symbols.error_rounded,
                    title: l.errorGeneric,
                    message: l.errorNetwork,
                  ),
                ),
                data: (series) => series == null
                    // Kayıt silinmiş (ör. kaynak yeniden eşitlendi): sonsuz
                    // yükleme yerine bulunamadı durumu göster.
                    ? Center(
                        child: HStreamEmptyState(
                          icon: Symbols.video_library_rounded,
                          title: l.errorEmpty,
                          message: l.noSeriesMessage,
                        ),
                      )
                    : _SeriesContent(
                        series: series,
                        selectedSeason: _selectedSeason,
                        onSeasonSelected: (season) =>
                            setState(() => _selectedSeason = season),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteButton extends ConsumerWidget {
  const _FavoriteButton({required this.profileId, required this.mediaId});

  final int profileId;
  final int mediaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    final favorites =
        ref.watch(favoriteIdsStreamProvider(profileId)).value ?? const <int>{};
    final isFavorite = favorites.contains(mediaId);
    return HStreamIconButton(
      icon: Symbols.favorite_rounded,
      iconFill: isFavorite ? 1 : 0,
      color: isFavorite ? c.accent : c.text,
      tooltip: isFavorite ? l.removeFavorite : l.addFavorite,
      filled: true,
      onPressed: () => unawaited(
        ref.read(catalogRepositoryProvider).toggleFavorite(profileId, mediaId),
      ),
    );
  }
}

class _SeriesContent extends ConsumerWidget {
  const _SeriesContent({
    required this.series,
    required this.selectedSeason,
    required this.onSeasonSelected,
  });

  final MediaItem series;
  final int? selectedSeason;
  final ValueChanged<int?> onSeasonSelected;

  String _durationText(int seconds) {
    final d = Duration(seconds: seconds);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final episodesAsync = ref.watch(_seriesEpisodesProvider(series.id));

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            HStreamTokens.radiusCard,
                          ),
                          child: SizedBox(
                            width: 118,
                            height: 177,
                            child: HStreamNetworkImage(
                              url: series.logo,
                              fit: BoxFit.cover,
                              cacheWidth: 360,
                              fallbackIcon: Symbols.video_library_rounded,
                              fallbackIconSize: 32,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                series.name,
                                style: text.headlineSmall,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (series.year != null)
                                    HStreamTag('${series.year}'),
                                  if (series.rating != null &&
                                      series.rating! > 0)
                                    HStreamTag(
                                      '★ ${series.rating!.toStringAsFixed(1)}',
                                    ),
                                  if (series.durationSeconds != null &&
                                      series.durationSeconds! > 0)
                                    HStreamTag(
                                      _durationText(series.durationSeconds!),
                                      icon: Symbols.schedule_rounded,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              HStreamExpandableText(
                                text: (series.description ?? '').trim().isEmpty
                                    ? l.noDescription
                                    : series.description!.trim(),
                                style: text.bodyMedium?.copyWith(
                                  color: c.muted,
                                  height: 1.45,
                                ),
                                maxLines: 4,
                                readMoreLabel: l.readMore,
                                showLessLabel: l.showLess,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: HStreamSectionHeader(
                title: l.episodes,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              ),
            ),
          ),
        ),
        ...episodesAsync.when(
          loading: () => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: HStreamLoadingView(label: l.episodesLoading),
              ),
            ),
          ],
          error: (_, _) => [
            SliverToBoxAdapter(
              child: HStreamEmptyState(
                icon: Symbols.error_rounded,
                title: l.episodesError,
                message: l.errorNetwork,
                action: HStreamButton(
                  label: l.retry,
                  icon: Symbols.refresh_rounded,
                  variant: HStreamButtonVariant.secondary,
                  onPressed: () =>
                      ref.invalidate(_seriesEpisodesProvider(series.id)),
                ),
              ),
            ),
          ],
          data: (allEpisodes) {
            if (allEpisodes.isEmpty) {
              return [
                SliverToBoxAdapter(
                  child: HStreamEmptyState(
                    icon: Symbols.playlist_remove_rounded,
                    title: l.noEpisodes,
                    message: '',
                  ),
                ),
              ];
            }
            final seasons = {
              for (final e in allEpisodes) e.seasonNumber ?? 1,
            }.toList()..sort();
            final activeSeason =
                (selectedSeason != null && seasons.contains(selectedSeason))
                ? selectedSeason!
                : seasons.first;
            final episodes = allEpisodes
                .where((e) => (e.seasonNumber ?? 1) == activeSeason)
                .toList();
            final names = {for (final e in allEpisodes) e.id: series.name};
            return [
              if (seasons.length > 1)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: seasons.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final season = seasons[index];
                        return HStreamChip(
                          label: l.season(season),
                          selected: season == activeSeason,
                          onTap: () => onSeasonSelected(season),
                        );
                      },
                    ),
                  ),
                ),
              SliverToBoxAdapter(child: const SizedBox(height: 8)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                sliver: SliverList.separated(
                  itemCount: episodes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final episode = episodes[index];
                    final number = episode.episodeNumber ?? index + 1;
                    final subtitle = [
                      l.episode(number),
                      if (episode.durationSeconds != null &&
                          episode.durationSeconds! > 0)
                        formatClock(
                          Duration(seconds: episode.durationSeconds!),
                        ),
                    ].join(' · ');
                    return RepaintBoundary(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: HStreamFocusCard(
                            onTap: () => unawaited(
                              launchPlayer(
                                context,
                                ref,
                                items: episodes,
                                index: index,
                                episodeSeriesNames: names,
                              ),
                            ),
                            padding: const EdgeInsets.all(10),
                            borderRadius: HStreamTokens.radiusCard,
                            backgroundColor: c.surface,
                            focusedBackgroundColor: c.surfaceHigh,
                            normalBorderColor: c.border,
                            semanticLabel: episode.name,
                            child: Row(
                              children: [
                                HStreamNetworkImage(
                                  url: episode.logo,
                                  width: 72,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  cacheWidth: 220,
                                  borderRadius: BorderRadius.circular(8),
                                  fallbackIcon: Symbols.play_circle_rounded,
                                  fallbackIconSize: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        episode.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.bodyLarge?.copyWith(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      HStreamMonoText(
                                        subtitle,
                                        fontSize: 11,
                                        color: c.muted,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                DownloadActionButton(item: episode),
                                const SizedBox(width: 4),
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: c.surfaceHigh,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Symbols.play_arrow_rounded,
                                    color: c.text,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ];
          },
        ),
      ],
    );
  }
}
