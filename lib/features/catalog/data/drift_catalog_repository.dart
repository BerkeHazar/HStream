import '../../../core/database/app_database.dart';
import '../../../core/database/daos/catalog_dao.dart';
import '../../../core/database/enums.dart';
import '../domain/catalog_repository.dart';

/// [CatalogRepository] arayüzünün Drift tabanlı gerçeklemesi.
class DriftCatalogRepository implements CatalogRepository {
  const DriftCatalogRepository(this._db);

  final AppDatabase _db;

  CatalogDao get _dao => _db.catalogDao;

  @override
  Stream<List<Category>> watchCategories(
    int profileId,
    CategoryKind kind, {
    bool hideLocked = true,
  }) => _dao.watchCategories(profileId, kind, hideLocked: hideLocked);

  @override
  Future<List<Category>> getCategories(int profileId, CategoryKind kind) =>
      _dao.getCategories(profileId, kind);

  @override
  Future<List<MediaItem>> getMediaPage({
    required int profileId,
    required MediaKind kind,
    int? categoryId,
    MediaCursor? after,
    int limit = 60,
    Set<int> excludedCategoryIds = const {},
    bool hideAdult = false,
  }) => _dao.getMediaPage(
    profileId: profileId,
    kind: kind,
    categoryId: categoryId,
    after: after,
    limit: limit,
    excludedCategoryIds: excludedCategoryIds,
    hideAdult: hideAdult,
  );

  @override
  Future<MediaItem?> getMediaById(int id) => _dao.getMediaById(id);

  @override
  Stream<MediaItem?> watchMediaById(int id) => _dao.watchMediaById(id);

  @override
  Future<List<MediaItem>> getMediaByIds(List<int> ids) =>
      _dao.getMediaByIds(ids);

  @override
  Future<List<MediaItem>> searchMedia({
    required int profileId,
    required String query,
    MediaKind? kind,
    int limit = 40,
    Set<int> excludedCategoryIds = const {},
    bool hideAdult = false,
  }) => _dao.searchMedia(
    profileId: profileId,
    query: query,
    kind: kind,
    limit: limit,
    excludedCategoryIds: excludedCategoryIds,
    hideAdult: hideAdult,
  );

  @override
  Future<List<MediaItem>> getGuideChannels(int profileId) =>
      _dao.getGuideChannels(profileId);

  @override
  Future<Set<String>> getLiveTvgIds(int profileId) =>
      _dao.getLiveTvgIds(profileId);

  @override
  Future<List<MediaItem>> getEpisodes({
    required int sourceId,
    required String seriesRef,
  }) => _dao.getEpisodes(sourceId: sourceId, seriesRef: seriesRef);

  @override
  Future<MediaItem?> getSeriesByRef({
    required int sourceId,
    required String seriesRef,
  }) => _dao.getSeriesByRef(sourceId: sourceId, seriesRef: seriesRef);

  @override
  Future<List<HistoryEntry>> getHistory(int profileId, {int limit = 200}) =>
      _dao.getAllHistory(profileId, limit: limit);

  @override
  Stream<Set<int>> watchFavoriteIds(int profileId) =>
      _dao.watchFavoriteIds(profileId);

  @override
  Future<bool> isFavorite(int profileId, int mediaId) =>
      _dao.isFavorite(profileId, mediaId);

  @override
  Future<bool> toggleFavorite(int profileId, int mediaId) =>
      _dao.toggleFavorite(profileId, mediaId);

  @override
  Future<List<MediaItem>> getFavorites({
    required int profileId,
    MediaKind? kind,
    int limit = 200,
    int offset = 0,
    Set<int> excludedCategoryIds = const {},
    bool hideAdult = false,
  }) => _dao.getFavorites(
    profileId: profileId,
    kind: kind,
    limit: limit,
    offset: offset,
    excludedCategoryIds: excludedCategoryIds,
    hideAdult: hideAdult,
  );

  @override
  Future<HistoryEntry?> getHistoryEntry(int profileId, int mediaId) =>
      _dao.getHistoryEntry(profileId, mediaId);

  @override
  Stream<HistoryEntry?> watchHistoryEntry(int profileId, int mediaId) =>
      _dao.watchHistoryEntry(profileId, mediaId);

  @override
  Future<void> saveProgress({
    required int profileId,
    required int mediaId,
    required int positionMs,
    required int durationMs,
    bool completed = false,
  }) => _dao.saveProgress(
    profileId: profileId,
    mediaId: mediaId,
    positionMs: positionMs,
    durationMs: durationMs,
    completed: completed,
  );

  @override
  Future<void> clearHistory(int profileId) => _dao.clearHistory(profileId);

  @override
  Future<void> deleteHistoryEntry(int profileId, int mediaId) =>
      _dao.deleteHistoryEntry(profileId, mediaId);

  @override
  Future<List<MediaItem>> getContinueWatching(
    int profileId, {
    int limit = 20,
  }) => _dao.getContinueWatching(profileId, limit: limit);

  @override
  Future<List<MediaItem>> getRecentChannels(
    int profileId, {
    int limit = 20,
  }) => _dao.getRecentChannels(profileId, limit: limit);

  @override
  Future<CatalogCounts> countByProfile(int profileId) =>
      _dao.countByProfile(profileId);

  @override
  Stream<Set<int>> watchLockedCategoryIds(int profileId) =>
      _dao.watchLockedCategoryIds(profileId);

  @override
  Future<Set<int>> getLockedCategoryIds(int profileId) =>
      _dao.getLockedCategoryIds(profileId);

  @override
  Future<void> setCategoryLocked(int profileId, int categoryId, bool locked) =>
      _dao.setCategoryLocked(profileId, categoryId, locked);

  @override
  Future<void> clearLocks(int profileId) => _dao.clearLocks(profileId);

  @override
  Stream<void> watchChanges() => _db.watchCatalogChanges();
}
