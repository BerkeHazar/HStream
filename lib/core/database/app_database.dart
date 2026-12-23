import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'daos/catalog_dao.dart';
import 'daos/download_dao.dart';
import 'enums.dart';
import 'daos/epg_dao.dart';
import 'daos/profile_dao.dart';
import 'daos/source_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// HStream SQLite veritabanı (Drift).
///
/// Ağır sorgular `NativeDatabase.createInBackground` sayesinde arka plan
/// isolate'inde çalışır. Tam metin arama `media_fts` FTS5 sanal tablosuyla,
/// harici içerik + tetikleyicilerle yapılır.
@DriftDatabase(
  tables: [
    Profiles,
    Sources,
    Categories,
    MediaItems,
    EpgProgrammes,
    FavoriteItems,
    HistoryEntries,
    ParentalLocks,
    Downloads,
  ],
  daos: [ProfileDao, SourceDao, CatalogDao, EpgDao, DownloadDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Dosya tabanlı veritabanını arka plan isolate'inde açar.
  static AppDatabase open(File file) {
    return AppDatabase(NativeDatabase.createInBackground(file));
  }

  /// Testler için bellek içi veritabanı.
  static AppDatabase memory() {
    return AppDatabase(NativeDatabase.memory());
  }

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createSearchInfrastructure();
      await _createIndexes();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(downloads);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_downloads_profile ON downloads(profile_id, created_at)',
        );
      }
      if (from < 3) {
        // Eski ayrıştırıcı, `added` zaman damgasındaki rakamlardan yıl
        // çıkarıp filmlerin tamamına yanlışlıkla "2004" yazıyordu. Ayrıntısı
        // henüz çekilmemiş Xtream filmlerindeki bu değeri temizle; doğru yıl
        // bir sonraki senkronizasyon veya ayrıntı isteğiyle gelir. Ayrıntısı
        // dolu kayıtlarda yıl `get_vod_info` yanıtından geldiği için korunur.
        await customStatement(
          "UPDATE media_items SET year = NULL "
          "WHERE kind = 'movie' AND year = 2004 AND description IS NULL "
          "AND source_id IN (SELECT id FROM sources WHERE kind = 'xtream')",
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _createIndexes() async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_categories_source ON categories(source_id, kind)',
      'CREATE INDEX IF NOT EXISTS idx_media_category ON media_items(category_id, sort_order, id)',
      'CREATE INDEX IF NOT EXISTS idx_media_series ON media_items(source_id, series_ref, season_number, episode_number)',
      'CREATE INDEX IF NOT EXISTS idx_media_tvg ON media_items(tvg_id)',
      'CREATE INDEX IF NOT EXISTS idx_epg_channel_start ON epg_programmes(channel_id, start)',
      'CREATE INDEX IF NOT EXISTS idx_favorites_profile ON favorite_items(profile_id, added_at)',
      'CREATE INDEX IF NOT EXISTS idx_history_profile ON history_entries(profile_id, updated_at)',
      'CREATE INDEX IF NOT EXISTS idx_sources_profile ON sources(profile_id)',
      'CREATE INDEX IF NOT EXISTS idx_downloads_profile ON downloads(profile_id, created_at)',
    ];
    for (final sql in statements) {
      await customStatement(sql);
    }
  }

  /// FTS5 harici içerik tablosu ve senkron tetikleyicileri.
  Future<void> _createSearchInfrastructure() async {
    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS media_fts USING fts5(
        name,
        normalized_name,
        content='media_items',
        content_rowid='id',
        tokenize='unicode61 remove_diacritics 2'
      )
    ''');
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS media_items_ai AFTER INSERT ON media_items BEGIN
        INSERT INTO media_fts(rowid, name, normalized_name)
        VALUES (new.id, new.name, new.normalized_name);
      END
    ''');
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS media_items_ad AFTER DELETE ON media_items BEGIN
        INSERT INTO media_fts(media_fts, rowid, name, normalized_name)
        VALUES ('delete', old.id, old.name, old.normalized_name);
      END
    ''');
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS media_items_au AFTER UPDATE ON media_items BEGIN
        INSERT INTO media_fts(media_fts, rowid, name, normalized_name)
        VALUES ('delete', old.id, old.name, old.normalized_name);
        INSERT INTO media_fts(rowid, name, normalized_name)
        VALUES (new.id, new.name, new.normalized_name);
      END
    ''');
    // Tablo boşken kurulumda tutarlılık için yeniden indeksleme.
    await customStatement(
      "INSERT INTO media_fts(media_fts) VALUES('rebuild')",
    );
  }

  /// Tüm FTS indeksini yeniden oluşturur (bakım / onarım için).
  Future<void> rebuildSearchIndex() async {
    await customStatement("INSERT INTO media_fts(media_fts) VALUES('rebuild')");
  }

  /// Katalog, geçmiş, favoriler ve kilitlerdeki her değişiklikte tetiklenen
  /// akış. Ana sayfa gibi özet ekranları veriyi tazelemek için dinler.
  Stream<void> watchCatalogChanges() {
    return tableUpdates(
      TableUpdateQuery.onAllTables([
        mediaItems,
        categories,
        sources,
        favoriteItems,
        historyEntries,
        parentalLocks,
        downloads,
      ]),
    ).map((_) {});
  }
}
