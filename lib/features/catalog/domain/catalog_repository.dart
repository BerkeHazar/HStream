import '../../../core/database/app_database.dart';
import '../../../core/database/daos/catalog_dao.dart';
import '../../../core/database/enums.dart';

/// Katalog, favoriler, izleme geçmişi ve ebeveyn kilidi için domain arayüzü.
///
/// Sunum katmanı veritabanına doğrudan değil bu arayüz üzerinden erişir.
abstract interface class CatalogRepository {
  Stream<List<Category>> watchCategories(
    int profileId,
    CategoryKind kind, {
    bool hideLocked = true,
  });

  Future<List<Category>> getCategories(int profileId, CategoryKind kind);

  Future<List<MediaItem>> getMediaPage({
    required int profileId,
    required MediaKind kind,
    int? categoryId,
    MediaCursor? after,
    int limit = 60,
    Set<int> excludedCategoryIds = const {},
    bool hideAdult = false,
  });

  Future<MediaItem?> getMediaById(int id);

  Stream<MediaItem?> watchMediaById(int id);

  Future<List<MediaItem>> getMediaByIds(List<int> ids);

  Future<List<MediaItem>> searchMedia({
    required int profileId,
    required String query,
    MediaKind? kind,
    int limit = 40,
    Set<int> excludedCategoryIds = const {},
    bool hideAdult = false,
  });

  Future<List<MediaItem>> getGuideChannels(int profileId);

  Future<Set<String>> getLiveTvgIds(int profileId);

  Future<List<MediaItem>> getEpisodes({
    required int sourceId,
    required String seriesRef,
  });

  /// Bir dizi kaydını seri kimliğiyle bulur.
  Future<MediaItem?> getSeriesByRef({
    required int sourceId,
    required String seriesRef,
  });

  /// Profilin izleme geçmişi (en yeni önce).
  Future<List<HistoryEntry>> getHistory(int profileId, {int limit = 200});

  Stream<Set<int>> watchFavoriteIds(int profileId);

  Future<bool> isFavorite(int profileId, int mediaId);

  Future<bool> toggleFavorite(int profileId, int mediaId);

  Future<List<MediaItem>> getFavorites({
    required int profileId,
    MediaKind? kind,
    int limit = 200,
    int offset = 0,
    Set<int> excludedCategoryIds = const {},
    bool hideAdult = false,
  });

  Future<HistoryEntry?> getHistoryEntry(int profileId, int mediaId);

  Stream<HistoryEntry?> watchHistoryEntry(int profileId, int mediaId);

  Future<void> saveProgress({
    required int profileId,
    required int mediaId,
    required int positionMs,
    required int durationMs,
    bool completed = false,
  });

  Future<void> clearHistory(int profileId);

  /// Tek bir içeriğin izleme geçmişi kaydını siler.
  Future<void> deleteHistoryEntry(int profileId, int mediaId);

  Future<List<MediaItem>> getContinueWatching(int profileId, {int limit = 20});

  Future<List<MediaItem>> getRecentChannels(int profileId, {int limit = 20});

  Future<CatalogCounts> countByProfile(int profileId);

  Stream<Set<int>> watchLockedCategoryIds(int profileId);

  Future<Set<int>> getLockedCategoryIds(int profileId);

  Future<void> setCategoryLocked(int profileId, int categoryId, bool locked);

  Future<void> clearLocks(int profileId);

  /// Katalog, kaynak, favori, geçmiş ve kilit değişikliklerinde tetiklenir.
  Stream<void> watchChanges();
}
