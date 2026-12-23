import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/catalog_dao.dart';
import '../../../core/database/enums.dart';

// Ev ekranı ve katalog özetleri için türetilmiş sağlayıcılar.
//
// Hepsi `catalogChangesProvider`'a abonedir; kaynak, favori, geçmiş veya kilit
// değiştiğinde kendiliğinden tazelenir. Riverpod yenileme sırasında önceki
// değeri korur, böylece liste boşalıp yeniden dolmaz.

/// "İzlemeye devam et" içerikleri (yarım kalan film ve bölümler).
final continueWatchingProvider =
    FutureProvider.autoDispose<List<MediaItem>>((ref) async {
      final profileId = ref.watch(activeProfileIdProvider);
      ref.watch(catalogChangesProvider);
      if (profileId == null) return const [];
      return ref.watch(catalogRepositoryProvider).getContinueWatching(profileId);
    });

/// Devam eden içeriklerin kalınan yer bilgisi (içerik kimliği → geçmiş kaydı).
final continueProgressProvider =
    FutureProvider.autoDispose<Map<int, HistoryEntry>>((ref) async {
      final profileId = ref.watch(activeProfileIdProvider);
      ref.watch(catalogChangesProvider);
      if (profileId == null) return const {};
      final rows = await ref
          .watch(catalogRepositoryProvider)
          .getHistory(profileId);
      return {for (final row in rows) row.mediaId: row};
    });

/// Son izlenen canlı kanallar.
final recentChannelsProvider =
    FutureProvider.autoDispose<List<MediaItem>>((ref) async {
      final profileId = ref.watch(activeProfileIdProvider);
      ref.watch(catalogChangesProvider);
      if (profileId == null) return const [];
      return ref.watch(catalogRepositoryProvider).getRecentChannels(profileId);
    });

/// Profilin tüm favorileri (en yeni önce).
final favoriteMediaProvider =
    FutureProvider.autoDispose<List<MediaItem>>((ref) async {
      final profileId = ref.watch(activeProfileIdProvider);
      ref.watch(catalogChangesProvider);
      if (profileId == null) return const [];
      return ref
          .watch(catalogRepositoryProvider)
          .getFavorites(
            profileId: profileId,
            excludedCategoryIds: ref.watch(hiddenCategoryIdsProvider),
            hideAdult: ref.watch(parentalLockUnknownProvider),
          );
    });

/// Tür başına favori film / diziler.
final mediaFavoritesProvider =
    FutureProvider.autoDispose.family<List<MediaItem>, MediaKind>((ref, kind) async {
      final profileId = ref.watch(activeProfileIdProvider);
      ref.watch(catalogChangesProvider);
      if (profileId == null) return const [];
      return ref.watch(catalogRepositoryProvider).getFavorites(
        profileId: profileId,
        kind: kind,
        excludedCategoryIds: ref.watch(hiddenCategoryIdsProvider),
        hideAdult: ref.watch(parentalLockUnknownProvider),
      );
    });

/// Ana sayfadaki film ve dizi rafları için ilk sayfa.
///
/// Gizli (kilitli) kategorilerdeki içerikler elenir.
final homeMoviesProvider =
    FutureProvider.autoDispose<List<MediaItem>>((ref) async {
      return _homeShelf(ref, MediaKind.movie);
    });

final homeSeriesProvider =
    FutureProvider.autoDispose<List<MediaItem>>((ref) async {
      return _homeShelf(ref, MediaKind.series);
    });

Future<List<MediaItem>> _homeShelf(Ref ref, MediaKind kind) async {
  final profileId = ref.watch(activeProfileIdProvider);
  ref.watch(catalogChangesProvider);
  final hidden = ref.watch(hiddenCategoryIdsProvider);
  final lockUnknown = ref.watch(parentalLockUnknownProvider);
  if (profileId == null) return const [];
  final page = await ref
      .watch(catalogRepositoryProvider)
      .getMediaPage(
        profileId: profileId,
        kind: kind,
        limit: 20,
        excludedCategoryIds: hidden,
        hideAdult: lockUnknown,
      );
  return [
    for (final item in page)
      if (item.categoryId == null || !hidden.contains(item.categoryId))
        if (!(lockUnknown && item.isAdult)) item,
  ];
}

/// Profil başına içerik sayıları (canlı / film / dizi / bölüm).
final catalogCountsProvider = FutureProvider.autoDispose
    .family<CatalogCounts, int>((ref, profileId) async {
      ref.watch(catalogChangesProvider);
      return ref.watch(catalogRepositoryProvider).countByProfile(profileId);
    });
