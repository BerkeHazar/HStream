import 'package:drift/drift.dart';

import 'enums.dart';

/// İzleyici profilleri. Her profilin kendi kaynakları, favorileri, geçmişi ve
/// ebeveyn kilidi vardır. Tema ve dil uygulama genelindedir.
class Profiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
}

/// İçerik kaynakları. Xtream kullanıcı adı/şifresi burada tutulmaz;
/// `SecretStore` üzerinden platform güvenli deposunda saklanır.
class Sources extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get profileId =>
      integer().references(Profiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get kind => textEnum<SourceKind>()();

  /// M3U / Xtream taban adresi ya da yerel M3U dosyasının kopya yolu.
  TextColumn get url => text()();
  TextColumn get epgUrl => text().nullable()();
  TextColumn get userAgent => text().nullable()();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
}

/// Kaynak içindeki kategoriler (M3U `group-title`, Xtream kategorileri).
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sourceId =>
      integer().references(Sources, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => textEnum<CategoryKind>()();
  TextColumn get name => text()();
  TextColumn get normalizedName => text()();
  BoolColumn get isAdult => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {sourceId, kind, normalizedName},
  ];
}

/// Kanallar, filmler, diziler ve bölümler için birleşik içerik tablosu.
///
/// [stableKey] kaynak içinde kararlı bir kimliktir; senkronizasyonlarda aynı
/// satır güncellenir, böylece favori ve izleme geçmişi bağlantıları korunur.
@TableIndex(name: 'idx_media_source_kind', columns: {#sourceId, #kind})
class MediaItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sourceId =>
      integer().references(Sources, #id, onDelete: KeyAction.cascade)();
  IntColumn get categoryId => integer()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.setNull)();
  TextColumn get kind => textEnum<MediaKind>()();
  TextColumn get stableKey => text()();
  TextColumn get name => text()();
  TextColumn get normalizedName => text()();

  /// M3U / doğrudan oynatılabilir kaynaklarda tam URL.
  TextColumn get url => text().nullable()();

  /// Xtream içinde stream/episode kimliği; URL oynatma anında üretilir.
  TextColumn get streamRef => text().nullable()();
  TextColumn get logo => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get groupTitle => text().nullable()();
  TextColumn get tvgId => text().nullable()();
  IntColumn get channelNumber => integer().nullable()();

  /// Bölümlerin bağlı olduğu Xtream dizi kimliği (series_id).
  TextColumn get seriesRef => text().nullable()();
  IntColumn get seasonNumber => integer().nullable()();
  IntColumn get episodeNumber => integer().nullable()();
  IntColumn get year => integer().nullable()();
  RealColumn get rating => real().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  TextColumn get containerExtension => text().nullable()();
  TextColumn get userAgent => text().nullable()();
  TextColumn get referrer => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isAdult => boolean().withDefault(const Constant(false))();
  DateTimeColumn get addedAt => dateTime().clientDefault(DateTime.now)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {sourceId, kind, stableKey},
  ];
}

/// XMLTV programları. `channelId`, XMLTV `channel/@id` değerinin küçük harfe
/// çevrilmiş halidir; M3U `tvg-id` ve Xtream `epg_channel_id` ile eşlenir.
class EpgProgrammes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get channelId => text()();
  DateTimeColumn get start => dateTime()();
  DateTimeColumn get end => dateTime()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get category => text().nullable()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {channelId, start, title},
  ];
}

/// Profile özel favoriler.
class FavoriteItems extends Table {
  IntColumn get profileId =>
      integer().references(Profiles, #id, onDelete: KeyAction.cascade)();
  IntColumn get mediaId =>
      integer().references(MediaItems, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get addedAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column<Object>> get primaryKey => {profileId, mediaId};
}

/// İzleme geçmişi ve devam konumları (film / bölüm).
class HistoryEntries extends Table {
  IntColumn get profileId =>
      integer().references(Profiles, #id, onDelete: KeyAction.cascade)();
  IntColumn get mediaId =>
      integer().references(MediaItems, #id, onDelete: KeyAction.cascade)();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column<Object>> get primaryKey => {profileId, mediaId};
}

/// Çevrimdışı indirilen film ve bölümler.
class Downloads extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get profileId =>
      integer().references(Profiles, #id, onDelete: KeyAction.cascade)();
  IntColumn get mediaId =>
      integer().references(MediaItems, #id, onDelete: KeyAction.cascade)();
  TextColumn get status => textEnum<DownloadStatus>()();
  IntColumn get downloadedBytes => integer().withDefault(const Constant(0))();
  IntColumn get totalBytes => integer().withDefault(const Constant(0))();
  TextColumn get filePath => text().nullable()();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {profileId, mediaId},
  ];
}

/// Ebeveyn kilidi ile kilitlenen kategoriler.
class ParentalLocks extends Table {
  IntColumn get profileId =>
      integer().references(Profiles, #id, onDelete: KeyAction.cascade)();
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get lockedAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column<Object>> get primaryKey => {profileId, categoryId};
}
