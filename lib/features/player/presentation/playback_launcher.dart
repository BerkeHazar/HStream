import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../domain/player_service.dart';

/// Oynatıcı rotasına `extra` olarak geçirilen başlatma bilgisi.
@immutable
class PlayerLaunch {
  const PlayerLaunch({
    required this.tracks,
    required this.index,
    this.startPosition,
  });

  final List<PlaybackTrack> tracks;
  final int index;
  final Duration? startPosition;
}

/// [MediaItem] kaydını oynatma kuyruğu öğesine dönüştürür.
PlaybackTrack playbackTrackFromItem(
  MediaItem item, {
  String? seriesName,
  int? profileId,
}) {
  final isLive = item.kind == MediaKind.live;
  String? subtitle;
  switch (item.kind) {
    case MediaKind.live:
      subtitle = item.channelNumber != null
          ? '#${item.channelNumber}'
          : item.groupTitle;
    case MediaKind.movie:
      subtitle = item.year?.toString();
    case MediaKind.series:
      subtitle = item.year?.toString();
    case MediaKind.episode:
      final season = item.seasonNumber;
      final episode = item.episodeNumber;
      final code = (season != null && episode != null)
          ? 'S$season E$episode'
          : (episode != null ? 'E$episode' : null);
      subtitle = [seriesName, code].whereType<String>().join(' · ');
  }
  return PlaybackTrack(
    mediaId: item.id,
    title: item.name,
    subtitle: subtitle,
    isLive: isLive,
    logo: item.logo,
    channelNumber: item.channelNumber,
    tvgId: item.tvgId,
    seasonNumber: item.seasonNumber,
    episodeNumber: item.episodeNumber,
    directUrl: item.url,
    containerExtension: item.containerExtension,
    seriesKey: item.kind == MediaKind.episode
        ? ((item.seriesRef?.trim().isNotEmpty ?? false)
              ? item.seriesRef!.trim()
              : (seriesName?.trim().isNotEmpty ?? false)
              ? seriesName!.trim()
              : null)
        : null,
    profileId: profileId,
  );
}

/// VOD içeriği için kayıtlı devam konumunu döner (yoksa / bitmişse `null`).
Future<Duration?> resolveResumePosition(
  CatalogRepository repository, {
  required int profileId,
  required int mediaId,
}) async {
  final entry = await repository.getHistoryEntry(profileId, mediaId);
  if (entry == null || entry.completed) return null;
  if (entry.positionMs < 5000) return null;
  if (entry.durationMs > 0 && entry.positionMs >= entry.durationMs * 0.95) {
    return null;
  }
  return Duration(milliseconds: entry.positionMs);
}

/// Aynı anda iki oynatıcı rotasının üst üste açılmasını engelleyen kilit.
bool _launching = false;

/// Oynatma kuyruğunu başlatır ve oynatıcı rotasını açar.
///
/// Film ve bölümlerde kayıtlı konumdan devam edilir; canlı kanalda geçmişe
/// "son izlenen" kaydı düşülür (oynatıcı açıldığında).
///
/// Çift dokunuşta ikinci çağrı yoksayılır; oynatıcı kapanınca kilit açılır.
Future<void> launchPlayer(
  BuildContext context,
  WidgetRef ref, {
  required List<MediaItem> items,
  required int index,
  Map<int, String> episodeSeriesNames = const {},
}) async {
  if (_launching) return;
  _launching = true;
  try {
    await _launchPlayerRoute(
      context,
      ref,
      items: items,
      index: index,
      episodeSeriesNames: episodeSeriesNames,
    );
  } finally {
    _launching = false;
  }
}

Future<void> _launchPlayerRoute(
  BuildContext context,
  WidgetRef ref, {
  required List<MediaItem> items,
  required int index,
  Map<int, String> episodeSeriesNames = const {},
}) async {
  if (items.isEmpty || index < 0 || index >= items.length) return;
  final profileId = ref.read(activeProfileIdProvider);
  if (profileId == null) return;
  final repository = ref.read(catalogRepositoryProvider);
  final tracks = [
    for (final item in items)
      playbackTrackFromItem(
        item,
        seriesName: episodeSeriesNames[item.id],
        profileId: profileId,
      ),
  ];
  final selected = items[index];
  Duration? start;
  if (selected.kind == MediaKind.movie ||
      selected.kind == MediaKind.episode) {
    start = await resolveResumePosition(
      repository,
      profileId: profileId,
      mediaId: selected.id,
    );
  }
  if (!context.mounted) return;
  await context.push(
    '/player',
    extra: PlayerLaunch(tracks: tracks, index: index, startPosition: start),
  );
}

/// Tek bir filmi/bölümü kuyruğu olmadan (veya kendi kuyruğuyla) oynatır.
Future<void> launchSingleItem(
  BuildContext context,
  WidgetRef ref, {
  required MediaItem item,
  List<MediaItem>? queue,
  int? index,
  String? seriesName,
}) async {
  var list = queue ?? [item];
  var startIndex = index ?? list.indexWhere((e) => e.id == item.id);
  // Tek bölüm açıldığında (son izlenenler, indirilenler) o sezonun tüm
  // bölümlerini kuyruğa ekle; oynatıcıdaki sezon listesi ve sonraki bölüm
  // düğmesi çalışsın.
  if (queue == null && item.kind == MediaKind.episode) {
    final seriesRef = item.seriesRef?.trim();
    if (seriesRef != null && seriesRef.isNotEmpty) {
      final repository = ref.read(catalogRepositoryProvider);
      var episodes = await repository.getEpisodes(
        sourceId: item.sourceId,
        seriesRef: seriesRef,
      );
      if (episodes.isEmpty) {
        final series = await repository.getSeriesByRef(
          sourceId: item.sourceId,
          seriesRef: seriesRef,
        );
        if (series != null) {
          try {
            await ref
                .read(syncServiceProvider)
                .ensureSeriesEpisodes(series.id);
          } catch (_) {
            // Bölümler alınamazsa yalnız bu bölüm oynatılır.
          }
          episodes = await repository.getEpisodes(
            sourceId: item.sourceId,
            seriesRef: seriesRef,
          );
        }
      }
      final selected = episodes.indexWhere((e) => e.id == item.id);
      if (selected >= 0) {
        list = episodes;
        startIndex = selected;
      }
    }
  }
  if (!context.mounted) return;
  await launchPlayer(
    context,
    ref,
    items: list,
    index: startIndex < 0 ? 0 : startIndex,
    episodeSeriesNames: {
      if (seriesName != null && item.kind == MediaKind.episode)
        for (final entry in list)
          if (entry.kind == MediaKind.episode) entry.id: seriesName,
    },
  );
}
