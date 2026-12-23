import 'package:drift/drift.dart';

import '../../utils/search_text.dart';
import '../app_database.dart';
import '../enums.dart';
import '../tables.dart';

part 'catalog_dao.g.dart';

/// Keyset (cursor) tabanlı sayfalama imleci.
class MediaCursor {
  const MediaCursor({required this.sortOrder, required this.id});

  final int sortOrder;
  final int id;

  static MediaCursor? fromItem(MediaItem item) =>
      MediaCursor(sortOrder: item.sortOrder, id: item.id);
}

/// Profil başına içerik sayıları.
class CatalogCounts {
  const CatalogCounts({
    required this.live,
    required this.movie,
    required this.series,
    required this.episodes,
  });

  final int live;
  final int movie;
  final int series;
  final int episodes;

  static const empty = CatalogCounts(live: 0, movie: 0, series: 0, episodes: 0);
}

/// Katalog, favoriler, geçmiş, arama ve ebeveyn kilidi sorguları.
@DriftAccessor(
  tables: [
    Categories,
    MediaItems,
    FavoriteItems,
    HistoryEntries,
    ParentalLocks,
    Sources,
  ],
)
class CatalogDao extends DatabaseAccessor<AppDatabase>
    with _$CatalogDaoMixin {
  CatalogDao(super.db);

  // ---------------------------------------------------------------------------
  // Kategoriler
  // ---------------------------------------------------------------------------

  /// Profildeki kaynakların, içerik barındıran kategorilerini izler.
  ///
  /// [hideLocked] true ise ebeveyn kilidi bulunan kategoriler listelenmez.
  Stream<List<Category>> watchCategories(
    int profileId,
    CategoryKind kind, {
    bool hideLocked = true,
  }) {
    final lockedFilter = hideLocked
        ? 'AND NOT EXISTS (SELECT 1 FROM parental_locks pl '
              'WHERE pl.profile_id = ? AND pl.category_id = c.id)'
        : '';
    return customSelect(
      '''
      SELECT c.* FROM categories c
      JOIN sources s ON s.id = c.source_id
      WHERE s.profile_id = ? AND c.kind = ?
        AND EXISTS (SELECT 1 FROM media_items m WHERE m.category_id = c.id)
        $lockedFilter
      ORDER BY c.sort_order, c.name COLLATE NOCASE
      ''',
      variables: [
        Variable.withInt(profileId),
        Variable.withString(kind.name),
        if (hideLocked) Variable.withInt(profileId),
      ],
      readsFrom: {categories, sources, mediaItems, parentalLocks},
    ).watch().map(
      (rows) => rows.map((row) => categories.map(row.data)).toList(),
    );
  }

  /// Kategorileri (kilitliler dahil) anlık olarak döndürür.
  Future<List<Category>> getCategories(int profileId, CategoryKind kind) async {
    final rows = await customSelect(
      '''
      SELECT c.* FROM categories c
      JOIN sources s ON s.id = c.source_id
      WHERE s.profile_id = ? AND c.kind = ?
      ORDER BY c.sort_order, c.name COLLATE NOCASE
      ''',
      variables: [Variable.withInt(profileId), Variable.withString(kind.name)],
      readsFrom: {categories, sources},
    ).get();
    return rows.map((row) => categories.map(row.data)).toList();
  }

  // ---------------------------------------------------------------------------
  // Listeleme ve arama
  // ---------------------------------------------------------------------------

  /// Kanalları / filmleri / dizileri keyset sayfalama ile getirir.
  ///
  /// Sıralama `(sort_order, id)` üzerindendir; derin OFFSET taraması yapılmaz.
  Future<List<MediaItem>> getMediaPage({
    required int profileId,
    required MediaKind kind,
    int? categoryId,
    MediaCursor? after,
    int limit = 60,
    Set<int> excludedCategoryIds = const {},
    bool hideAdult = false,
  }) {
    final profileSources = selectOnly(sources)
      ..addColumns([sources.id])
      ..where(sources.profileId.equals(profileId));
    final query = select(mediaItems)
      ..where(
        (m) => m.kind.equalsValue(kind) & m.sourceId.isInQuery(profileSources),
      );
    if (categoryId != null) {
      query.where((m) => m.categoryId.equals(categoryId));
    }
    if (excludedCategoryIds.isNotEmpty) {
      // NULL kategori her zaman görünür kalır (NOT IN NULL'u elemez).
      query.where(
        (m) =>
            m.categoryId.isNull() |
            m.categoryId.isNotIn(excludedCategoryIds),
      );
    }
    if (hideAdult) {
      query.where((m) => m.isAdult.equals(false));
    }
    if (after != null) {
      query.where(
        (m) =>
            m.sortOrder.isBiggerThanValue(after.sortOrder) |
            (m.sortOrder.equals(after.sortOrder) &
                m.id.isBiggerThanValue(after.id)),
      );
    }
    query
      ..orderBy([
        (m) => OrderingTerm.asc(m.sortOrder),
        (m) => OrderingTerm.asc(m.id),
      ])
      ..limit(limit);
    return query.get();
  }

  Future<MediaItem?> getMediaById(int id) {
    return (select(mediaItems)..where((m) => m.id.equals(id)))
        .getSingleOrNull();
  }

  Stream<MediaItem?> watchMediaById(int id) {
    return (select(mediaItems)..where((m) => m.id.equals(id))).watchSingleOrNull();
  }

  Future<List<MediaItem>> getMediaByIds(List<int> ids) async {
    if (ids.isEmpty) return const [];
    final rows = await (select(mediaItems)..where((m) => m.id.isIn(ids))).get();
    final byId = {for (final row in rows) row.id: row};
    return [for (final id in ids) if (byId[id] != null) byId[id]!];
  }

  /// FTS5 ile önek araması. Sonuçlar alaka sırasına (`rank`) göredir.
  Future<List<MediaItem>> searchMedia({
    required int profileId,
    required String query,
    MediaKind? kind,
    int limit = 40,
    Set<int> excludedCategoryIds = const {},
    bool hideAdult = false,
  }) async {
    final fts = buildFtsQuery(query);
    if (fts.isEmpty) return const [];
    final filters = <String>[];
    final variables = <Variable<Object>>[
      Variable.withString(fts),
      Variable.withInt(profileId),
    ];
    if (kind != null) {
      filters.add('AND m.kind = ?');
      variables.add(Variable.withString(kind.name));
    }
    if (excludedCategoryIds.isNotEmpty) {
      final placeholders = List.filled(excludedCategoryIds.length, '?').join(', ');
      filters.add(
        'AND (m.category_id IS NULL OR m.category_id NOT IN ($placeholders))',
      );
      variables.addAll(excludedCategoryIds.map(Variable.withInt));
    }
    if (hideAdult) filters.add('AND m.is_adult = 0');
    variables.add(Variable.withInt(limit));
    final rows = await customSelect(
      '''
      SELECT m.* FROM media_fts f
      JOIN media_items m ON m.id = f.rowid
      JOIN sources s ON s.id = m.source_id
      WHERE media_fts MATCH ? AND s.profile_id = ? ${filters.join(' ')}
      ORDER BY f.rank
      LIMIT ?
      ''',
      variables: variables,
      readsFrom: {mediaItems, sources},
    ).get();
    return rows.map((row) => mediaItems.map(row.data)).toList();
  }

  /// EPG eşleşmesi olan (tvgId dolu) canlı kanallar; kanal numarasına göre.
  Future<List<MediaItem>> getGuideChannels(int profileId) {
    final profileSources = selectOnly(sources)
      ..addColumns([sources.id])
      ..where(sources.profileId.equals(profileId));
    return (select(mediaItems)
          ..where(
            (m) =>
                m.kind.equalsValue(MediaKind.live) &
                m.sourceId.isInQuery(profileSources) &
                m.tvgId.isNotNull(),
          )
          ..orderBy([
            (m) => OrderingTerm.asc(m.channelNumber),
            (m) => OrderingTerm.asc(m.name),
          ]))
        .get();
  }

  /// Profildeki canlı kanalların EPG kimlikleri (küçük harf).
  Future<Set<String>> getLiveTvgIds(int profileId) async {
    final profileSources = selectOnly(sources)
      ..addColumns([sources.id])
      ..where(sources.profileId.equals(profileId));
    final rows = await (selectOnly(mediaItems)
          ..addColumns([mediaItems.tvgId])
          ..where(
            mediaItems.kind.equalsValue(MediaKind.live) &
                mediaItems.sourceId.isInQuery(profileSources) &
                mediaItems.tvgId.isNotNull(),
          ))
        .get();
    return {
      for (final row in rows)
        if (row.read(mediaItems.tvgId) != null) row.read(mediaItems.tvgId)!,
    };
  }

  /// Bir dizi kaydını seri kimliğiyle bulur (bölümlerden diziye ulaşmak için).
  Future<MediaItem?> getSeriesByRef({
    required int sourceId,
    required String seriesRef,
  }) {
    return (select(mediaItems)
          ..where(
            (m) =>
                m.sourceId.equals(sourceId) &
                m.kind.equalsValue(MediaKind.series) &
                (m.seriesRef.equals(seriesRef) | m.streamRef.equals(seriesRef)),
          )
          ..limit(1))
        .getSingleOrNull();
  }

  /// Bir dizinin bölümleri (sezon, bölüm sırasına göre).
  Future<List<MediaItem>> getEpisodes({
    required int sourceId,
    required String seriesRef,
  }) {
    return (select(mediaItems)
          ..where(
            (m) =>
                m.sourceId.equals(sourceId) &
                m.kind.equalsValue(MediaKind.episode) &
                m.seriesRef.equals(seriesRef),
          )
          ..orderBy([
            (m) => OrderingTerm.asc(m.seasonNumber),
            (m) => OrderingTerm.asc(m.episodeNumber),
            (m) => OrderingTerm.asc(m.id),
          ]))
        .get();
  }

  // ---------------------------------------------------------------------------
  // Favoriler
  // ---------------------------------------------------------------------------

  Stream<Set<int>> watchFavoriteIds(int profileId) {
    return (select(favoriteItems)
          ..where((f) => f.profileId.equals(profileId)))
        .watch()
        .map((rows) => rows.map((f) => f.mediaId).toSet());
  }

  Future<bool> isFavorite(int profileId, int mediaId) async {
    final row = await (select(favoriteItems)
          ..where(
            (f) => f.profileId.equals(profileId) & f.mediaId.equals(mediaId),
          )
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  /// Favori durumunu değiştirir ve yeni durumu döner.
  Future<bool> toggleFavorite(int profileId, int mediaId) {
    return transaction(() async {
      final existing = await (select(favoriteItems)
            ..where(
              (f) => f.profileId.equals(profileId) & f.mediaId.equals(mediaId),
            ))
          .getSingleOrNull();
      if (existing != null) {
        await (delete(favoriteItems)
              ..where(
                (f) => f.profileId.equals(profileId) & f.mediaId.equals(mediaId),
              ))
            .go();
        return false;
      }
      await into(favoriteItems).insert(
        FavoriteItemsCompanion.insert(profileId: profileId, mediaId: mediaId),
      );
      return true;
    });
  }

  Future<List<MediaItem>> getFavorites({
    required int profileId,
    MediaKind? kind,
    int limit = 200,
    int offset = 0,
    Set<int> excludedCategoryIds = const {},
    bool hideAdult = false,
  }) async {
    // Tür filtresi SQL'de, LIMIT'ten önce uygulanır; aksi hâlde ilk sayfadaki
    // başka tür favorileri yüzünden liste eksik görünebilir.
    var condition = favoriteItems.profileId.equals(profileId);
    if (kind != null) condition = condition & mediaItems.kind.equalsValue(kind);
    if (excludedCategoryIds.isNotEmpty) {
      condition =
          condition &
          (mediaItems.categoryId.isNull() |
              mediaItems.categoryId.isNotIn(excludedCategoryIds));
    }
    if (hideAdult) condition = condition & mediaItems.isAdult.equals(false);
    final query = select(mediaItems).join([
      innerJoin(favoriteItems, favoriteItems.mediaId.equalsExp(mediaItems.id)),
    ])
      ..where(condition)
      ..orderBy([OrderingTerm.desc(favoriteItems.addedAt)])
      ..limit(limit, offset: offset);
    final rows = await query.get();
    return [for (final row in rows) row.readTable(mediaItems)];
  }

  /// Tüm profillerde bir medya öğesine ait favorileri temizler.
  Future<void> removeFavoriteEverywhere(int mediaId) {
    return (delete(favoriteItems)..where((f) => f.mediaId.equals(mediaId))).go();
  }

  // ---------------------------------------------------------------------------
  // Geçmiş ve devam konumları
  // ---------------------------------------------------------------------------

  Future<HistoryEntry?> getHistoryEntry(int profileId, int mediaId) {
    return (select(historyEntries)
          ..where(
            (h) => h.profileId.equals(profileId) & h.mediaId.equals(mediaId),
          ))
        .getSingleOrNull();
  }

  Stream<HistoryEntry?> watchHistoryEntry(int profileId, int mediaId) {
    return (select(historyEntries)
          ..where(
            (h) => h.profileId.equals(profileId) & h.mediaId.equals(mediaId),
          ))
        .watchSingleOrNull();
  }

  Future<void> saveProgress({
    required int profileId,
    required int mediaId,
    required int positionMs,
    required int durationMs,
    bool completed = false,
  }) {
    return into(historyEntries).insertOnConflictUpdate(
      HistoryEntriesCompanion.insert(
        profileId: profileId,
        mediaId: mediaId,
        positionMs: Value(positionMs < 0 ? 0 : positionMs),
        durationMs: Value(durationMs < 0 ? 0 : durationMs),
        completed: Value(completed),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> clearHistory(int profileId) {
    return (delete(historyEntries)
          ..where((h) => h.profileId.equals(profileId)))
        .go();
  }

  /// Tek bir içeriğin geçmiş kaydını siler (listeden kaldır).
  Future<void> deleteHistoryEntry(int profileId, int mediaId) {
    return (delete(historyEntries)
          ..where(
            (h) => h.profileId.equals(profileId) & h.mediaId.equals(mediaId),
          ))
        .go();
  }

  /// "İzlemeye devam et": yarım kalmış film ve bölümler.
  Future<List<MediaItem>> getContinueWatching(
    int profileId, {
    int limit = 20,
  }) async {
    final query = select(mediaItems).join([
      innerJoin(historyEntries, historyEntries.mediaId.equalsExp(mediaItems.id)),
    ])
      ..where(
        historyEntries.profileId.equals(profileId) &
            historyEntries.completed.equals(false) &
            historyEntries.positionMs.isBiggerThanValue(0) &
            (mediaItems.kind.equalsValue(MediaKind.movie) |
                mediaItems.kind.equalsValue(MediaKind.episode)),
      )
      ..orderBy([OrderingTerm.desc(historyEntries.updatedAt)])
      ..limit(limit);
    final rows = await query.get();
    return [for (final row in rows) row.readTable(mediaItems)];
  }

  /// Son izlenen canlı kanallar.
  Future<List<MediaItem>> getRecentChannels(int profileId, {int limit = 20}) async {
    final query = select(mediaItems).join([
      innerJoin(historyEntries, historyEntries.mediaId.equalsExp(mediaItems.id)),
    ])
      ..where(
        historyEntries.profileId.equals(profileId) &
            mediaItems.kind.equalsValue(MediaKind.live),
      )
      ..orderBy([OrderingTerm.desc(historyEntries.updatedAt)])
      ..limit(limit);
    final rows = await query.get();
    return [for (final row in rows) row.readTable(mediaItems)];
  }

  /// Geçmişi tek seferde özetler: tüm girdiler (en yeni önce).
  Future<List<HistoryEntry>> getAllHistory(int profileId, {int limit = 200}) {
    return (select(historyEntries)
          ..where((h) => h.profileId.equals(profileId))
          ..orderBy([(h) => OrderingTerm.desc(h.updatedAt)])
          ..limit(limit))
        .get();
  }

  // ---------------------------------------------------------------------------
  // Sayımlar
  // ---------------------------------------------------------------------------

  Future<CatalogCounts> countByProfile(int profileId) async {
    Future<int> count(MediaKind kind) async {
      final countExp = mediaItems.id.count();
      final profileSources = selectOnly(sources)
        ..addColumns([sources.id])
        ..where(sources.profileId.equals(profileId));
      final query = selectOnly(mediaItems)
        ..addColumns([countExp])
        ..where(
          mediaItems.kind.equalsValue(kind) &
              mediaItems.sourceId.isInQuery(profileSources),
        );
      final row = await query.getSingle();
      return row.read(countExp) ?? 0;
    }

    final results = await Future.wait([
      count(MediaKind.live),
      count(MediaKind.movie),
      count(MediaKind.series),
      count(MediaKind.episode),
    ]);
    return CatalogCounts(
      live: results[0],
      movie: results[1],
      series: results[2],
      episodes: results[3],
    );
  }

  // ---------------------------------------------------------------------------
  // Ebeveyn kilidi
  // ---------------------------------------------------------------------------

  Stream<Set<int>> watchLockedCategoryIds(int profileId) {
    return (select(parentalLocks)
          ..where((p) => p.profileId.equals(profileId)))
        .watch()
        .map((rows) => rows.map((r) => r.categoryId).toSet());
  }

  Future<Set<int>> getLockedCategoryIds(int profileId) async {
    final rows = await (select(parentalLocks)
          ..where((p) => p.profileId.equals(profileId)))
        .get();
    return rows.map((r) => r.categoryId).toSet();
  }

  Future<void> setCategoryLocked(
    int profileId,
    int categoryId,
    bool locked,
  ) async {
    if (locked) {
      await into(parentalLocks).insert(
        ParentalLocksCompanion.insert(
          profileId: profileId,
          categoryId: categoryId,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    } else {
      await (delete(parentalLocks)
            ..where(
              (p) =>
                  p.profileId.equals(profileId) &
                  p.categoryId.equals(categoryId),
            ))
          .go();
    }
  }

  Future<void> clearLocks(int profileId) {
    return (delete(parentalLocks)
          ..where((p) => p.profileId.equals(profileId)))
        .go();
  }

  // ---------------------------------------------------------------------------
  // Senkronizasyon yazımları
  // ---------------------------------------------------------------------------

  /// Kategoriyi bulur ya da oluşturur ve kimliğini döner.
  Future<int> upsertCategory({
    required int sourceId,
    required CategoryKind kind,
    required String name,
    required String normalizedName,
    required bool isAdult,
    required int sortOrder,
  }) async {
    final existing = await (select(categories)
          ..where(
            (c) =>
                c.sourceId.equals(sourceId) &
                c.kind.equalsValue(kind) &
                c.normalizedName.equals(normalizedName),
          ))
        .getSingleOrNull();
    if (existing != null) {
      await (update(categories)..where((c) => c.id.equals(existing.id))).write(
        CategoriesCompanion(
          name: Value(name),
          isAdult: Value(isAdult),
          sortOrder: Value(sortOrder),
        ),
      );
      return existing.id;
    }
    return into(categories).insert(
      CategoriesCompanion.insert(
        sourceId: sourceId,
        kind: kind,
        name: name,
        normalizedName: normalizedName,
        isAdult: Value(isAdult),
        sortOrder: Value(sortOrder),
      ),
    );
  }

  /// Senkronizasyon sonrası bu kaynağa ait olmayan kategorileri siler.
  Future<void> deleteCategoriesExcept(int sourceId, Set<int> keepIds) async {
    final rows = await (select(categories)
          ..where((c) => c.sourceId.equals(sourceId)))
        .get();
    final stale = [
      for (final row in rows)
        if (!keepIds.contains(row.id)) row.id,
    ];
    for (final chunk in _chunks(stale, 400)) {
      await (delete(categories)..where((c) => c.id.isIn(chunk))).go();
    }
  }

  /// Kaynaktaki mevcut içerik anahtarlarını döner.
  Future<Set<String>> existingStableKeys(int sourceId) async {
    final rows = await customSelect(
      'SELECT kind, stable_key FROM media_items WHERE source_id = ?',
      variables: [Variable.withInt(sourceId)],
      readsFrom: {mediaItems},
    ).get();
    return {
      for (final row in rows)
        '${row.read<String>('kind')}|${row.read<String>('stable_key')}',
    };
  }

  /// İçerikleri toplu olarak ekler/günceller (kimlikleri korur).
  Future<void> upsertMediaBatch(List<MediaItemsCompanion> rows) async {
    if (rows.isEmpty) return;
    await batch((b) {
      for (final row in rows) {
        b.insert(
          mediaItems,
          row,
          onConflict: DoUpdate(
            (old) => row,
            target: [mediaItems.sourceId, mediaItems.kind, mediaItems.stableKey],
          ),
        );
      }
    });
  }

  /// Verilen anahtarlara sahip eski içerikleri siler.
  ///
  /// [kindKeys] öğeleri `tür|stableKey` biçimindedir (ör. `movie|movie:12`).
  /// Aynı stableKey farklı türde hâlâ mevcutsa o satır korunur.
  Future<void> deleteMediaByKeys(int sourceId, List<String> kindKeys) async {
    final byKind = <MediaKind, List<String>>{};
    for (final key in kindKeys) {
      final pipe = key.indexOf('|');
      if (pipe == -1) continue;
      final kind = MediaKind.values.asNameMap()[key.substring(0, pipe)];
      if (kind == null) continue;
      (byKind[kind] ??= []).add(key.substring(pipe + 1));
    }
    for (final entry in byKind.entries) {
      for (final chunk in _chunks(entry.value, 300)) {
        await (delete(mediaItems)
              ..where(
                (m) =>
                    m.sourceId.equals(sourceId) &
                    m.kind.equalsValue(entry.key) &
                    m.stableKey.isIn(chunk),
              ))
            .go();
      }
    }
  }

  Future<void> clearSourceContent(int sourceId) async {
    await transaction(() async {
      await (delete(mediaItems)..where((m) => m.sourceId.equals(sourceId))).go();
      await (delete(categories)..where((c) => c.sourceId.equals(sourceId))).go();
    });
  }

  Iterable<List<T>> _chunks<T>(List<T> items, int size) sync* {
    for (var i = 0; i < items.length; i += size) {
      yield items.sublist(i, i + size > items.length ? items.length : i + size);
    }
  }
}
