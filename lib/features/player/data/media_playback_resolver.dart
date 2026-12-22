import 'dart:io';

import '../../../core/database/app_database.dart';
import '../../sources/data/source_credentials.dart';
import '../domain/player_service.dart';

/// [PlaybackTrack] kimliğini veritabanındaki içerik ve kaynak bilgisiyle
/// eşleyip gerçek yayın adresine dönüştürür.
///
/// M3U kayıtlarında adres doğrudan kullanılır; Xtream kayıtlarında giriş
/// bilgileri güvenli depodan okunup adres oynatma anında üretilir.
class MediaPlaybackResolver implements PlaybackTrackResolver {
  MediaPlaybackResolver({required this._db, required SourceCredentialsStore credentials})
    :
       _resolver = SourceUrlResolver(secrets: credentials);

  final AppDatabase _db;
  final SourceUrlResolver _resolver;

  @override
  Future<PlaybackSource> resolve(PlaybackTrack track) async {
    final item = await _db.catalogDao.getMediaById(track.mediaId);
    if (item == null) {
      throw StateError('İçerik bulunamadı: ${track.mediaId}');
    }
    // İndirilen içerik varsa önce yerel dosyadan oynat (çevrimdışı çalışır).
    final download = await _db.downloadDao.getCompletedForMedia(
      item.id,
      profileId: track.profileId,
    );
    final localPath = download?.filePath;
    if (localPath != null && localPath.isNotEmpty) {
      final file = File(localPath);
      if (await file.exists()) {
        return PlaybackSource(url: localPath);
      }
    }
    String? directUrl = item.url?.trim();
    if (directUrl != null && directUrl.isEmpty) directUrl = null;
    if (directUrl == null &&
        track.directUrl != null &&
        track.directUrl!.isNotEmpty) {
      directUrl = track.directUrl;
    }
    final String url;
    if (directUrl != null) {
      url = directUrl;
    } else {
      final source = await _db.sourceDao.getById(item.sourceId);
      if (source == null) {
        throw StateError('Kaynak bulunamadı: ${item.sourceId}');
      }
      final resolved = await _resolver.resolve(
        sourceId: item.sourceId,
        sourceBaseUrl: source.url,
        kind: item.kind.name,
        streamRef: item.streamRef,
        containerExtension:
            item.containerExtension ?? track.containerExtension,
      );
      url = resolved.url;
    }
    final headers = <String, String>{};
    final userAgent = item.userAgent?.trim();
    if (userAgent != null && userAgent.isNotEmpty) {
      headers['User-Agent'] = userAgent;
    }
    final referrer = item.referrer?.trim();
    if (referrer != null && referrer.isNotEmpty) {
      headers['Referer'] = referrer;
    }
    return PlaybackSource(url: url, headers: headers);
  }
}
