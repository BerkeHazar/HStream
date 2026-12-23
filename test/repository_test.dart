import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/core/database/app_database.dart';
import 'package:hstream/core/database/daos/catalog_dao.dart';
import 'package:hstream/core/database/enums.dart';
import 'package:hstream/core/utils/search_text.dart';
import 'package:hstream/features/catalog/data/drift_catalog_repository.dart';

void main() {
  late AppDatabase db;
  late DriftCatalogRepository repo;
  late int profileId;
  late int sourceId;

  setUp(() async {
    db = AppDatabase.memory();
    repo = DriftCatalogRepository(db);
    profileId = await db.profileDao.create('Test');
    sourceId = await db.sourceDao.create(
      profileId: profileId,
      name: 'Kaynak',
      kind: SourceKind.m3uUrl,
      url: 'http://example.com/list.m3u',
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> addCategory(CategoryKind kind, String name) {
    return db.catalogDao.upsertCategory(
      sourceId: sourceId,
      kind: kind,
      name: name,
      normalizedName: normalizeSearchText(name),
      isAdult: false,
      sortOrder: 0,
    );
  }

  Future<void> addItem({
    required MediaKind kind,
    required String name,
    required String key,
    int? categoryId,
    String? url,
    int? sortOrder,
    int? channelNumber,
    String? tvgId,
    String? seriesRef,
    int? season,
    int? episode,
    String? streamRef,
    bool isAdult = false,
  }) {
    return db.catalogDao.upsertMediaBatch([
      MediaItemsCompanion.insert(
        sourceId: sourceId,
        categoryId: Value(categoryId),
        kind: kind,
        stableKey: key,
        name: name,
        normalizedName: normalizeSearchText(name),
        url: Value(url),
        streamRef: Value(streamRef),
        tvgId: Value(tvgId),
        channelNumber: Value(channelNumber),
        seriesRef: Value(seriesRef),
        seasonNumber: Value(season),
        episodeNumber: Value(episode),
        sortOrder: Value(sortOrder ?? 0),
        isAdult: Value(isAdult),
      ),
    ]);
  }

  test('keyset sayfalama tüm kanalları sırayla döner', () async {
    for (var i = 1; i <= 5; i++) {
      await addItem(
        kind: MediaKind.live,
        name: 'Kanal $i',
        key: 'live:$i',
        sortOrder: i,
        channelNumber: i,
      );
    }
    final page1 = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
      limit: 2,
    );
    expect(page1.map((e) => e.name), ['Kanal 1', 'Kanal 2']);

    final page2 = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
      limit: 2,
      after: MediaCursor.fromItem(page1.last),
    );
    expect(page2.map((e) => e.name), ['Kanal 3', 'Kanal 4']);

    final page3 = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
      limit: 2,
      after: MediaCursor.fromItem(page2.last),
    );
    expect(page3.map((e) => e.name), ['Kanal 5']);

    final page4 = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
      limit: 2,
      after: MediaCursor.fromItem(page3.last),
    );
    expect(page4, isEmpty);
  });

  test('FTS5 araması Türkçe karakter ve önek eşleşmesi yapar', () async {
    await addItem(kind: MediaKind.live, name: 'İstanbul TV', key: 'live:1');
    await addItem(kind: MediaKind.live, name: 'TRT 1', key: 'live:2');
    await addItem(kind: MediaKind.movie, name: 'İstanbul Film', key: 'movie:1');

    expect(
      (await repo.searchMedia(
        profileId: profileId,
        query: 'istanbul',
      )).map((e) => e.name),
      containsAll(<String>['İstanbul TV', 'İstanbul Film']),
    );
    expect(
      (await repo.searchMedia(
        profileId: profileId,
        query: 'ISTANBUL',
      )).map((e) => e.name),
      containsAll(<String>['İstanbul TV', 'İstanbul Film']),
    );
    expect(
      (await repo.searchMedia(
        profileId: profileId,
        query: 'ist',
      )).map((e) => e.name),
      containsAll(<String>['İstanbul TV', 'İstanbul Film']),
    );
    expect(
      (await repo.searchMedia(
        profileId: profileId,
        query: 'trt',
        kind: MediaKind.live,
      )).map((e) => e.name),
      ['TRT 1'],
    );
    final movies = await repo.searchMedia(
      profileId: profileId,
      query: 'istanbul',
      kind: MediaKind.movie,
    );
    expect(movies.map((e) => e.name), ['İstanbul Film']);
    expect(
      await repo.searchMedia(profileId: profileId, query: 'olmayan'),
      isEmpty,
    );
  });

  test('favori ekleme, listeleme ve kaldırma', () async {
    await addCategory(CategoryKind.live, 'Haber');
    await addItem(
      kind: MediaKind.live,
      name: 'Haber Kanalı',
      key: 'live:1',
    );
    final item = (await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
    )).single;

    expect(await repo.isFavorite(profileId, item.id), isFalse);
    expect(await repo.toggleFavorite(profileId, item.id), isTrue);
    expect(await repo.isFavorite(profileId, item.id), isTrue);
    expect(
      (await repo.getFavorites(profileId: profileId, kind: MediaKind.live))
          .map((e) => e.id),
      [item.id],
    );
    final favoriteIds = await repo.watchFavoriteIds(profileId).first;
    expect(favoriteIds, {item.id});

    expect(await repo.toggleFavorite(profileId, item.id), isFalse);
    expect(await repo.getFavorites(profileId: profileId), isEmpty);
  });

  test('favori türü ve gizli kategori süzgeci limitten önce uygulanır', () async {
    final categoryId = await addCategory(CategoryKind.movie, 'Gizli Filmler');
    await addItem(kind: MediaKind.movie, name: 'Film 1', key: 'movie:1');
    await addItem(
      kind: MediaKind.movie,
      name: 'Gizli Film',
      key: 'movie:2',
      categoryId: categoryId,
    );
    await addItem(kind: MediaKind.live, name: 'Canlı 1', key: 'live:1');
    await addItem(kind: MediaKind.live, name: 'Canlı 2', key: 'live:2');
    final movie = (await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.movie,
    )).firstWhere((e) => e.name == 'Film 1');
    final lives = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
    );
    final base = DateTime(2026, 1, 1);
    var minute = 0;
    Future<void> favorite(int id) {
      return db.into(db.favoriteItems).insert(
        FavoriteItemsCompanion.insert(
          profileId: profileId,
          mediaId: id,
          addedAt: Value(base.add(Duration(minutes: minute++))),
        ),
      );
    }

    // En yeni iki favori canlı; film üçüncü sırada (limitin dışında).
    await favorite(movie.id);
    for (final live in lives) {
      await favorite(live.id);
    }

    expect(
      (await repo.getFavorites(
        profileId: profileId,
        kind: MediaKind.movie,
        limit: 2,
      )).map((e) => e.name),
      ['Film 1'],
    );
    expect(
      (await repo.getFavorites(profileId: profileId, limit: 2)).length,
      2,
    );
    expect(
      await repo.getFavorites(
        profileId: profileId,
        excludedCategoryIds: {categoryId},
      ),
      isNot(contains(predicate<MediaItem>((m) => m.name == 'Gizli Film'))),
    );
  });

  test('son kanallar listesi geçmişteki yeni filmlerle dolmaz', () async {
    await addItem(kind: MediaKind.live, name: 'Canlı 1', key: 'live:1');
    for (var i = 1; i <= 3; i++) {
      await addItem(kind: MediaKind.movie, name: 'Film $i', key: 'movie:$i');
    }
    final live = (await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
    )).single;
    final movies = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.movie,
    );
    final base = DateTime(2026, 1, 1);
    Future<void> history(MediaItem item, int minutes) {
      return db.into(db.historyEntries).insert(
        HistoryEntriesCompanion.insert(
          profileId: profileId,
          mediaId: item.id,
          positionMs: const Value(1000),
          durationMs: const Value(10000),
          updatedAt: Value(base.add(Duration(minutes: minutes))),
        ),
      );
    }

    // Filmler daha yeni; canlı kanal üç filmden sonra geliyor.
    var minute = 0;
    for (final movie in movies) {
      await history(movie, ++minute);
    }
    await history(live, 0);

    expect(
      (await repo.getRecentChannels(profileId, limit: 1)).map((e) => e.name),
      ['Canlı 1'],
    );
    expect(
      (await repo.getContinueWatching(profileId, limit: 1)).map((e) => e.name),
      ['Film 3'],
    );
  });

  test('aynı anahtar farklı türde silinirken tür ayrılır', () async {
    await addItem(kind: MediaKind.live, name: 'Canlı', key: 'same');
    await addItem(kind: MediaKind.movie, name: 'Film', key: 'same');

    await db.catalogDao.deleteMediaByKeys(sourceId, ['live|same']);

    expect(
      await repo.getMediaPage(profileId: profileId, kind: MediaKind.live),
      isEmpty,
    );
    expect(
      (await repo.getMediaPage(
        profileId: profileId,
        kind: MediaKind.movie,
      )).map((e) => e.name),
      ['Film'],
    );
  });

  test('yetişkin içerik kilit bilinmezken temkinli gizlenir', () async {
    await addItem(
      kind: MediaKind.movie,
      name: 'Yetişkin',
      key: 'movie:adult',
      isAdult: true,
    );
    await addItem(kind: MediaKind.movie, name: 'Normal', key: 'movie:normal');

    expect(
      (await repo.getMediaPage(profileId: profileId, kind: MediaKind.movie))
          .length,
      2,
    );
    expect(
      (await repo.getMediaPage(
        profileId: profileId,
        kind: MediaKind.movie,
        hideAdult: true,
      )).map((e) => e.name),
      ['Normal'],
    );
  });

  test('izleme geçmişi, devam et ve son kanallar', () async {
    await addItem(kind: MediaKind.live, name: 'Canlı 1', key: 'live:1');
    await addItem(kind: MediaKind.movie, name: 'Film 1', key: 'movie:1');
    final live = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
    );
    final movie = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.movie,
    );

    await repo.saveProgress(
      profileId: profileId,
      mediaId: movie.single.id,
      positionMs: 60000,
      durationMs: 3600000,
    );
    await repo.saveProgress(
      profileId: profileId,
      mediaId: live.single.id,
      positionMs: 0,
      durationMs: 0,
    );

    final entry = await repo.getHistoryEntry(profileId, movie.single.id);
    expect(entry, isNotNull);
    expect(entry!.positionMs, 60000);
    expect(entry.completed, isFalse);

    expect(
      (await repo.getContinueWatching(profileId)).map((e) => e.name),
      ['Film 1'],
    );
    expect(
      (await repo.getRecentChannels(profileId)).map((e) => e.name),
      ['Canlı 1'],
    );

    await repo.clearHistory(profileId);
    expect(await repo.getContinueWatching(profileId), isEmpty);
    expect(await repo.getRecentChannels(profileId), isEmpty);
  });

  test('tek bir geçmiş kaydı silinir, diğerleri kalır', () async {
    await addItem(kind: MediaKind.live, name: 'Canlı 1', key: 'live:1');
    await addItem(kind: MediaKind.live, name: 'Canlı 2', key: 'live:2');
    await addItem(kind: MediaKind.movie, name: 'Film 1', key: 'movie:1');
    final lives = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
    );
    final movies = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.movie,
    );
    await repo.saveProgress(
      profileId: profileId,
      mediaId: movies.single.id,
      positionMs: 30000,
      durationMs: 3600000,
    );
    for (final live in lives) {
      await repo.saveProgress(
        profileId: profileId,
        mediaId: live.id,
        positionMs: 0,
        durationMs: 0,
      );
    }

    await repo.deleteHistoryEntry(profileId, movies.single.id);
    expect(
      await repo.getHistoryEntry(profileId, movies.single.id),
      isNull,
    );
    expect(await repo.getContinueWatching(profileId), isEmpty);
    expect(
      (await repo.getRecentChannels(profileId)).map((e) => e.name).toSet(),
      {'Canlı 1', 'Canlı 2'},
    );

    await repo.deleteHistoryEntry(profileId, lives.first.id);
    expect(
      (await repo.getRecentChannels(profileId)).map((e) => e.name),
      isNot(contains(lives.first.name)),
    );
  });

  test('ebeveyn kilidi kilitli kategorileri gizler', () async {
    final sports = await addCategory(CategoryKind.live, 'Spor');
    final adult = await addCategory(CategoryKind.live, 'Yetişkin');
    await addItem(
      kind: MediaKind.live,
      name: 'Spor 1',
      key: 'live:1',
      categoryId: sports,
    );
    await addItem(
      kind: MediaKind.live,
      name: 'Gece Kanalı',
      key: 'live:2',
      categoryId: adult,
    );

    expect(
      (await repo.watchCategories(profileId, CategoryKind.live).first)
          .map((c) => c.id),
      containsAll(<int>[sports, adult]),
    );

    await repo.setCategoryLocked(profileId, adult, true);
    expect(await repo.getLockedCategoryIds(profileId), {adult});
    final visible = await repo.watchCategories(
      profileId,
      CategoryKind.live,
    ).first;
    expect(visible.map((c) => c.id), [sports]);
    final all = await repo.watchCategories(
      profileId,
      CategoryKind.live,
      hideLocked: false,
    ).first;
    expect(all.map((c) => c.id), containsAll(<int>[sports, adult]));

    await repo.clearLocks(profileId);
    expect(await repo.getLockedCategoryIds(profileId), isEmpty);
  });

  test('sayımlar, bölümler ve dizi alanları', () async {
    final seriesCat = await addCategory(CategoryKind.series, 'Diziler');
    await addItem(kind: MediaKind.live, name: 'Canlı 1', key: 'live:1');
    await addItem(kind: MediaKind.movie, name: 'Film 1', key: 'movie:1');
    await addItem(
      kind: MediaKind.series,
      name: 'Dizi 1',
      key: 'series:42',
      streamRef: '42',
      categoryId: seriesCat,
    );
    await addItem(
      kind: MediaKind.episode,
      name: 'Bölüm 1',
      key: 'episode:1',
      seriesRef: '42',
      season: 1,
      episode: 1,
      streamRef: '101',
    );
    await addItem(
      kind: MediaKind.episode,
      name: 'Bölüm 2',
      key: 'episode:2',
      seriesRef: '42',
      season: 1,
      episode: 2,
      streamRef: '102',
    );

    final counts = await repo.countByProfile(profileId);
    expect(counts.live, 1);
    expect(counts.movie, 1);
    expect(counts.series, 1);
    expect(counts.episodes, 2);

    final episodes = await repo.getEpisodes(
      sourceId: sourceId,
      seriesRef: '42',
    );
    expect(episodes.map((e) => e.name), ['Bölüm 1', 'Bölüm 2']);
    expect(episodes.map((e) => e.episodeNumber), [1, 2]);
  });

  test('kaynak silme içeriği ve favorileri temizler; profiller izoledir', () async {
    await addItem(kind: MediaKind.live, name: 'Canlı 1', key: 'live:1');
    final item = (await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
    )).single;
    await repo.toggleFavorite(profileId, item.id);

    final otherProfile = await db.profileDao.create('Diğer');
    final otherSource = await db.sourceDao.create(
      profileId: otherProfile,
      name: 'Diğer Kaynak',
      kind: SourceKind.m3uUrl,
      url: 'http://example.com/other.m3u',
    );
    await db.catalogDao.upsertMediaBatch([
      MediaItemsCompanion.insert(
        sourceId: otherSource,
        kind: MediaKind.live,
        stableKey: 'live:1',
        name: 'Diğer Kanal',
        normalizedName: normalizeSearchText('Diğer Kanal'),
      ),
    ]);

    expect(
      (await repo.getMediaPage(profileId: profileId, kind: MediaKind.live))
          .map((e) => e.name),
      ['Canlı 1'],
    );
    expect(
      (await repo.getMediaPage(
        profileId: otherProfile,
        kind: MediaKind.live,
      )).map((e) => e.name),
      ['Diğer Kanal'],
    );

    await db.sourceDao.deleteSource(sourceId);
    expect(await repo.getMediaPage(profileId: profileId, kind: MediaKind.live), isEmpty);
    expect(await repo.getFavorites(profileId: profileId), isEmpty);

    await db.profileDao.deleteProfile(otherProfile);
    expect(
      await repo.getMediaPage(
        profileId: otherProfile,
        kind: MediaKind.live,
      ),
      isEmpty,
    );
  });

  test('içerik türü ve kategori filtresi birlikte çalışır', () async {
    final news = await addCategory(CategoryKind.live, 'Haber');
    await addItem(
      kind: MediaKind.live,
      name: 'Haber 1',
      key: 'live:1',
      categoryId: news,
    );
    await addItem(kind: MediaKind.live, name: 'Haber 2', key: 'live:2');
    await addItem(kind: MediaKind.movie, name: 'Film 1', key: 'movie:1');

    final onlyNews = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.live,
      categoryId: news,
    );
    expect(onlyNews.map((e) => e.name), ['Haber 1']);
    final movies = await repo.getMediaPage(
      profileId: profileId,
      kind: MediaKind.movie,
    );
    expect(movies.map((e) => e.name), ['Film 1']);
  });
}
