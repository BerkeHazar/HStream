/// HStream veritabanı ve senkronizasyonunda kullanılan temel enum'lar.
///
/// Bu dosya bilinçli olarak Flutter'a bağımlı değildir; isolate'ler içinde de
/// güvenle kullanılabilir.
library;

/// Kaynak türü.
enum SourceKind {
  /// Uzak M3U / M3U8 bağlantısı.
  m3uUrl,

  /// Cihazdan içe aktarılan yerel M3U / M3U8 dosyası.
  m3uFile,

  /// Xtream Codes API hesabı.
  xtream,
}

/// Medya türü. `episode`, bir diziye bağlı bölümleri temsil eder.
enum MediaKind { live, movie, series, episode }

/// [MediaKind] için kullanıcı arayüzü kategori türleri.
enum CategoryKind { live, movie, series }

/// Çevrimdışı indirme durumu.
enum DownloadStatus { queued, downloading, completed, failed, cancelled }

/// Kategori türü yardımcıları.
extension CategoryKindX on CategoryKind {
  MediaKind get primaryMediaKind => switch (this) {
    CategoryKind.live => MediaKind.live,
    CategoryKind.movie => MediaKind.movie,
    CategoryKind.series => MediaKind.series,
  };
}

/// Kategori türünden medya türüne eşleme (dizi bölümleri `series` altındadır).
CategoryKind categoryKindFor(MediaKind kind) => switch (kind) {
  MediaKind.live => CategoryKind.live,
  MediaKind.movie => CategoryKind.movie,
  MediaKind.series || MediaKind.episode => CategoryKind.series,
};
