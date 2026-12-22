import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/enums.dart';
import '../../../../core/motion/hstream_motion.dart';
import '../../../../core/theme/hstream_colors.dart';
import '../../../../core/utils/duration_format.dart';
import '../../../../core/widgets/hstream_common.dart';
import '../../../../core/widgets/hstream_focus_card.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../downloads/presentation/download_button.dart';
import '../../../player/presentation/playback_launcher.dart';

final _mediaByIdProvider = StreamProvider.autoDispose
    .family<MediaItem?, int>(
      (ref, id) => ref.watch(catalogRepositoryProvider).watchMediaById(id),
    );

final _historyProvider = StreamProvider.autoDispose
    .family<HistoryEntry?, ({int profileId, int mediaId})>(
      (ref, arg) => ref
          .watch(catalogRepositoryProvider)
          .watchHistoryEntry(arg.profileId, arg.mediaId),
    );

/// Film ayrıntı sayfası (alt sayfa): özet, yıl/süre/puan etiketleri,
/// devam konumu ve oynat / favori / indir düğmeleri.
///
/// Açıklama listede boş geldiyse Xtream ayrıntı isteğiyle tamamlanır.
/// [pageContext] ve [pageRef], sayfa kapandıktan sonra oynatıcıyı açmak için
/// kullanılan, çağıran ekrana ait hâlâ geçerli bağlamlardır.
Future<void> showMovieDetailsSheet(
  BuildContext pageContext,
  WidgetRef pageRef,
  MediaItem item,
) {
  return showModalBottomSheet<void>(
    context: pageContext,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 640),
    barrierColor: hstreamBarrierColor(pageContext),
    builder: (sheetContext) {
      final c = sheetContext.hstreamColors;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Material(
            color: c.surface,
            borderRadius: BorderRadius.circular(HStreamTokens.radiusSheet),
            clipBehavior: Clip.antiAlias,
            child: _MovieDetailsSheet(
              item: item,
              pageContext: pageContext,
              pageRef: pageRef,
            ),
          ),
        ),
      );
    },
  );
}

class _MovieDetailsSheet extends ConsumerStatefulWidget {
  const _MovieDetailsSheet({
    required this.item,
    required this.pageContext,
    required this.pageRef,
  });

  final MediaItem item;
  final BuildContext pageContext;
  final WidgetRef pageRef;

  @override
  ConsumerState<_MovieDetailsSheet> createState() => _MovieDetailsSheetState();
}

class _MovieDetailsSheetState extends ConsumerState<_MovieDetailsSheet> {
  bool _loadingDetails = false;

  @override
  void initState() {
    super.initState();
    final description = widget.item.description?.trim() ?? '';
    if (description.isEmpty) {
      _loadingDetails = true;
      unawaited(_loadDetails());
    }
  }

  Future<void> _loadDetails() async {
    try {
      await ref
          .read(syncServiceProvider)
          .ensureMovieDetails(widget.item.id);
    } catch (_) {
      // Açıklama alınamazsa "Açıklama yok." gösterilir.
    }
    if (mounted) setState(() => _loadingDetails = false);
  }

  String _formatDurationText(int seconds) {
    final d = Duration(seconds: seconds);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final item = widget.item;
    final media = ref.watch(_mediaByIdProvider(item.id)).value ?? item;
    final profileId = ref.watch(activeProfileIdProvider);
    final favoriteIds = profileId == null
        ? const <int>{}
        : ref.watch(favoriteIdsStreamProvider(profileId)).value ??
              const <int>{};
    final isFavorite = favoriteIds.contains(media.id);
    final entry = profileId == null
        ? null
        : ref
              .watch(
                _historyProvider((profileId: profileId, mediaId: media.id)),
              )
              .value;
    final positionMs = entry?.positionMs ?? 0;
    final durationMs = entry?.durationMs ?? 0;
    final resumable =
        entry != null &&
        !entry.completed &&
        positionMs >= 5000 &&
        (durationMs <= 0 || positionMs < (durationMs * 0.95).round());
    final progressRatio = durationMs > 0
        ? (positionMs / durationMs).clamp(0.0, 1.0)
        : null;
    final description = (media.description ?? '').trim();

    final playLabel = resumable
        ? l.resumeFrom(formatClock(Duration(milliseconds: positionMs)))
        : l.play;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
                  child: SizedBox(
                    width: 112,
                    height: 168,
                    child: HStreamNetworkImage(
                      url: media.logo,
                      fit: BoxFit.cover,
                      cacheWidth: 320,
                      fallbackIcon: Icons.movie_outlined,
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
                        media.name,
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (media.year != null) HStreamTag('${media.year}'),
                          if (media.rating != null && media.rating! > 0)
                            HStreamTag('★ ${media.rating!.toStringAsFixed(1)}'),
                          if (media.durationSeconds != null &&
                              media.durationSeconds! > 0)
                            HStreamTag(
                              _formatDurationText(media.durationSeconds!),
                              icon: Icons.schedule,
                            ),
                          if (media.containerExtension != null &&
                              media.containerExtension!.isNotEmpty)
                            HStreamTag(
                              media.containerExtension!.toUpperCase(),
                            ),
                        ],
                      ),
                      if (progressRatio != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(2),
                                child: SizedBox(
                                  height: 4,
                                  child: LinearProgressIndicator(
                                    value: progressRatio,
                                    minHeight: 4,
                                    backgroundColor: c.surfaceHigh,
                                    color: c.accent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              l.watchProgress(
                                (progressRatio * 100).floor(),
                              ),
                              style: text.bodySmall?.copyWith(
                                color: c.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                HStreamButton(
                  label: playLabel,
                  icon: resumable
                      ? Icons.play_arrow
                      : Icons.play_arrow_outlined,
                  onPressed: () {
                    Navigator.of(context).pop();
                    unawaited(
                      launchSingleItem(
                        widget.pageContext,
                        widget.pageRef,
                        item: media,
                      ),
                    );
                  },
                ),
                HStreamIconButton(
                  icon: isFavorite
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: isFavorite ? c.accent : c.text,
                  tooltip: isFavorite ? l.removeFavorite : l.addFavorite,
                  onPressed: profileId == null
                      ? null
                      : () => unawaited(
                          ref
                              .read(catalogRepositoryProvider)
                              .toggleFavorite(profileId, media.id),
                        ),
                ),
                DownloadActionButton(item: media),
              ],
            ),
            const SizedBox(height: 18),
            if (description.isEmpty && _loadingDetails)
              Row(
                children: [
                  HStreamLoaderSpinner(size: 18, semanticLabel: l.loading),
                  const SizedBox(width: 10),
                  Text(
                    l.loading,
                    style: text.bodyMedium?.copyWith(color: c.muted),
                  ),
                ],
              )
            else
              HStreamExpandableText(
                text: description.isEmpty ? l.noDescription : description,
                style: text.bodyMedium?.copyWith(
                  color: c.muted,
                  height: 1.45,
                ),
                maxLines: 4,
                readMoreLabel: l.readMore,
                showLessLabel: l.showLess,
              ),
            if (media.kind != MediaKind.movie) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: HStreamTag(switch (media.kind) {
                  MediaKind.live => l.typeLive,
                  MediaKind.movie => l.typeMovie,
                  MediaKind.series => l.typeSeries,
                  MediaKind.episode => l.typeEpisode,
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
