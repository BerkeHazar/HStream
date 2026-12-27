import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/network/dio_factory.dart';
import '../../../core/storage/secret_store.dart';
import '../../../core/utils/search_text.dart';
import '../../../core/utils/text_encoding.dart';
import '../../epg/data/xmltv_parser.dart';
import 'm3u_parser.dart';
import 'source_credentials.dart';
import 'xtream_client.dart';
import 'xtream_models.dart';

/// Kaynak ekleme formundan gelen doğrulanmış bilgiler.
class SourceInput {
  const SourceInput({
    required this.profileId,
    required this.name,
    required this.kind,
    required this.url,
    this.username,
    this.password,
    this.epgUrl,
    this.userAgent,
  });

  final int profileId;
  final String name;
  final SourceKind kind;
  final String url;
  final String? username;
  final String? password;
  final String? epgUrl;
  final String? userAgent;
}

enum SyncStage { connecting, fetching, parsing, saving, epg, done }

class SyncProgress {
  const SyncProgress(this.stage, {this.fraction, this.detail});

  final SyncStage stage;
  final double? fraction;
  final String? detail;
}

typedef SyncProgressCallback = void Function(SyncProgress progress);

/// Senkronizasyon iptali için bayrak ve ağ isteği iptal belirteci.
class SyncCancelToken {
  bool _cancelled = false;
  final CancelToken _dio = CancelToken();

  bool get isCancelled => _cancelled;

  /// Süren HTTP isteklerini anında kesmek için Dio belirteci.
  CancelToken get dio => _dio;

  void cancel() {
    _cancelled = true;
    if (!_dio.isCancelled) _dio.cancel('İptal edildi');
  }

  void throwIfCancelled() {
    if (_cancelled) {
      throw const SourceSyncException(
        SyncErrorKind.cancelled,
        'İşlem iptal edildi.',
      );
    }
  }
}

enum SyncErrorKind { network, auth, parse, empty, storage, cancelled, unknown }

class SourceSyncException implements Exception {
  const SourceSyncException(this.kind, this.message, [this.cause]);

  final SyncErrorKind kind;
  final String message;
  final Object? cause;

  @override
  String toString() => 'SourceSyncException($kind): $message';
}

class SyncSummary {
  const SyncSummary({
    required this.live,
    required this.movie,
    required this.series,
    required this.episodes,
    required this.epgProgrammes,
    this.epgSkipped = false,
  });

  final int live;
  final int movie;
  final int series;
  final int episodes;
  final int epgProgrammes;

  /// EPG alınamadıysa true; kaynak yine de başarıyla eklenmiştir.
  final bool epgSkipped;

  int get total => live + movie + series;
}

/// Kaynak ekleme, senkronizasyon ve EPG güncelleme servisi.
///
/// Ağ istekleri dışındaki ağır işler (M3U, XMLTV, Xtream JSON ayrıştırma)
/// isolate içinde çalışır. Veritabanı yazımları tek transaction'dadır; bu
/// yüzden senkronizasyon sürerken mevcut katalog görünür kalır.
class SourceSyncService {
  SourceSyncService({
    required this._db,
    required SecretStore secrets,
    Dio? dio,
  }) : // ignore: prefer_initializing_formals
          credentials = SourceCredentialsStore(secrets),
       // ignore: prefer_initializing_formals
       _dio = dio ?? createHStreamDio() {
    _fetcher = HttpFetcher(_dio);
  }

  final AppDatabase _db;
  final Dio _dio;
  final SourceCredentialsStore credentials;
  late final HttpFetcher _fetcher;

  AppDatabase get db => _db;

  // ---------------------------------------------------------------------------
  // Genel API
  // ---------------------------------------------------------------------------

  /// Yeni kaynak oluşturur ve hemen senkronize eder. Hata olursa yarım kalan
  /// kaynak kaydını ve giriş bilgilerini temizler.
  Future<SyncSummary> createAndSync(
    SourceInput input, {
    SyncProgressCallback? onProgress,
    SyncCancelToken? cancelToken,
  }) async {
    final token = cancelToken ?? SyncCancelToken();
    final validationError = validateInput(input);
    if (validationError != null) {
      throw SourceSyncException(SyncErrorKind.parse, validationError);
    }
    final url = input.kind == SourceKind.xtream
        ? normalizeXtreamBase(input.url)
        : input.url.trim();
    final sourceId = await _db.sourceDao.create(
      profileId: input.profileId,
      name: input.name,
      kind: input.kind,
      url: url,
      epgUrl: input.epgUrl,
      userAgent: input.userAgent,
    );
    try {
      if (input.kind == SourceKind.xtream) {
        await credentials.save(
          sourceId,
          SourceCredentials(
            username: input.username?.trim() ?? '',
            password: input.password ?? '',
          ),
        );
      }
      final source = await _db.sourceDao.getById(sourceId);
      if (source == null) {
        throw const SourceSyncException(
          SyncErrorKind.storage,
          'Kaynak kaydedilemedi.',
        );
      }
      return await _syncSource(
        source,
        onProgress: onProgress,
        cancelToken: token,
      );
    } catch (_) {
      await _db.sourceDao.deleteSource(sourceId);
      await credentials.delete(sourceId);
      rethrow;
    }
  }

  /// Mevcut kaynağı yeniden senkronize eder. Hata durumunda eski içerik korunur.
  Future<SyncSummary> resync(
    int sourceId, {
    SyncProgressCallback? onProgress,
    SyncCancelToken? cancelToken,
    bool includeEpg = true,
  }) async {
    final source = await _db.sourceDao.getById(sourceId);
    if (source == null) {
      throw const SourceSyncException(
        SyncErrorKind.storage,
        'Kaynak bulunamadı.',
      );
    }
    return _syncSource(
      source,
      onProgress: onProgress,
      cancelToken: cancelToken ?? SyncCancelToken(),
      includeEpg: includeEpg,
    );
  }

  /// Kaynağı, giriş bilgilerini ve yerel kopya dosyasını siler.
  Future<void> deleteSource(int sourceId) async {
    final source = await _db.sourceDao.getById(sourceId);
    await _db.sourceDao.deleteSource(sourceId);
    await credentials.delete(sourceId);
    if (source != null && source.kind == SourceKind.m3uFile) {
      final file = File(source.url);
      if (await file.exists()) {
        try {
          await file.delete();
        } on FileSystemException {
          // Dosya zaten silinmişse yoksay.
        }
      }
    }
  }

  /// Form doğrulaması: hata mesajı döner ya da null.
  String? validateInput(SourceInput input) {
    if (input.name.trim().isEmpty) return 'Kaynak adı boş olamaz.';
    if (input.name.trim().length > 80) return 'Kaynak adı en fazla 80 karakter olabilir.';
    switch (input.kind) {
      case SourceKind.xtream:
        if (!_isHttpUrl(input.url)) return 'Geçerli bir sunucu adresi gir.';
        if ((input.username ?? '').trim().isEmpty) return 'Kullanıcı adı boş olamaz.';
        if ((input.password ?? '').isEmpty) return 'Şifre boş olamaz.';
      case SourceKind.m3uUrl:
        if (!_isHttpUrl(input.url)) return 'Geçerli bir M3U bağlantısı gir.';
      case SourceKind.m3uFile:
        if (input.url.trim().isEmpty) return 'Bir M3U dosyası seç.';
    }
    final epg = input.epgUrl?.trim();
    if (epg != null && epg.isNotEmpty && !_isHttpUrl(epg)) {
      return 'EPG adresi geçerli bir http(s) bağlantısı olmalı.';
    }
    return null;
  }

  bool _isHttpUrl(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return false;
    if ((value.startsWith('http://') || value.startsWith('https://'))) {
      final uri = Uri.tryParse(value);
      return uri != null && uri.host.isNotEmpty;
    }
    return false;
  }

  /// M3U içeriğinin gerçek bir liste olduğuna dair makul bir işaret arar.
  ///
  /// Başlık varsa içerik listenin kendisidir. Başlıksız listelerde en az bir
  /// akış adresi (ya da yerel dosya için göreli yol) bulunmalıdır; böylece HTML
  /// hata sayfası veya düz metin yanıtı katalog silme işlemine dönüşmez.
  bool _looksLikePlaylist(
    String content,
    ParsedM3uPlaylist playlist,
    SourceKind kind,
  ) {
    if (content.contains('#EXTM3U')) return true;
    const schemes = {
      'http',
      'https',
      'rtmp',
      'rtmps',
      'rtsp',
      'rtp',
      'udp',
      'file',
    };
    return playlist.entries.any((entry) {
      final uri = Uri.tryParse(entry.url);
      if (uri == null) return false;
      if (uri.scheme.isNotEmpty) {
        return schemes.contains(uri.scheme.toLowerCase());
      }
      return kind == SourceKind.m3uFile &&
          !entry.url.contains('<') &&
          !entry.url.contains(' ');
    });
  }

  Future<SyncSummary> _syncSource(
    Source source, {
    required SyncProgressCallback? onProgress,
    required SyncCancelToken cancelToken,
    bool includeEpg = true,
  }) async {
    void report(SyncStage stage, double fraction, [String? detail]) {
      onProgress?.call(SyncProgress(stage, fraction: fraction, detail: detail));
    }

    try {
      report(SyncStage.connecting, 0.02);
      cancelToken.throwIfCancelled();
      final summary = switch (source.kind) {
        SourceKind.m3uUrl || SourceKind.m3uFile => await _syncM3u(
          source,
          report: report,
          cancelToken: cancelToken,
          includeEpg: includeEpg,
        ),
        SourceKind.xtream => await _syncXtream(
          source,
          report: report,
          cancelToken: cancelToken,
          includeEpg: includeEpg,
        ),
      };
      // İçerik bu noktada kaydedilmiştir. Sonradan gelen iptal (ör. EPG
      // indirmesi sırasında) kaydedilmiş katalogu geri almaz; yalnızca isteğe
      // bağlı adımlar atlanır. Bu yüzden senkron tamamlanmış sayılır.
      await _db.sourceDao.markSynced(source.id, DateTime.now());
      report(SyncStage.done, 1);
      return summary;
    } on SourceSyncException {
      rethrow;
    } on XtreamException catch (error) {
      if (cancelToken.isCancelled) {
        throw const SourceSyncException(
          SyncErrorKind.cancelled,
          'İşlem iptal edildi.',
        );
      }
      throw _mapXtreamError(error);
    } on DioException catch (error) {
      throw _mapDioError(error);
    } on FileSystemException catch (error) {
      throw SourceSyncException(
        SyncErrorKind.storage,
        'Dosya okunamadı.',
        error,
      );
    } catch (error) {
      throw SourceSyncException(
        SyncErrorKind.unknown,
        'Beklenmeyen bir hata oluştu.',
        error,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // M3U senkronizasyonu
  // ---------------------------------------------------------------------------

  Future<SyncSummary> _syncM3u(
    Source source, {
    required void Function(SyncStage, double, [String?]) report,
    required SyncCancelToken cancelToken,
    required bool includeEpg,
  }) async {
    report(SyncStage.fetching, 0.1);
    final String content;
    if (source.kind == SourceKind.m3uFile) {
      final file = File(source.url);
      if (!await file.exists()) {
        throw const SourceSyncException(
          SyncErrorKind.storage,
          'M3U dosyası bulunamadı.',
        );
      }
      content = decodeTextBytes(await file.readAsBytes());
    } else {
      content = await _fetcher.getText(
        source.url,
        userAgent: source.userAgent,
        cancelToken: cancelToken.dio,
      );
    }
    cancelToken.throwIfCancelled();

    report(SyncStage.parsing, 0.45);
    final ParsedM3uPlaylist playlist;
    try {
      playlist = await Isolate.run(() => parseM3u(content));
    } catch (error) {
      throw SourceSyncException(SyncErrorKind.parse, 'M3U içeriği okunamadı.', error);
    }
    cancelToken.throwIfCancelled();

    // HTML hata sayfası ya da düz metin yanıtı satır satır "kanal" sanılabilir;
    // böyle bir yanıtın mevcut katalogu silmesini engelle.
    if (!_looksLikePlaylist(content, playlist, source.kind)) {
      throw const SourceSyncException(
        SyncErrorKind.parse,
        'M3U içeriği tanınamadı; mevcut katalog korundu.',
      );
    }

    final entries = <_IncomingEntry>[];
    for (final entry in playlist.entries) {
      final group = (entry.groupTitle?.trim().isNotEmpty ?? false)
          ? entry.groupTitle!.trim()
          : (entry.kind == MediaKind.movie ? 'Filmler' : 'Diğer');
      entries.add(
        _IncomingEntry(
          kind: entry.kind,
          stableKey: _hashKey(entry.url),
          name: entry.name,
          groupTitle: group,
          url: entry.url,
          logo: entry.logo,
          tvgId: entry.tvgId,
          channelNumber: entry.channelNumber ?? entry.order + 1,
          durationSeconds: entry.durationSeconds,
          userAgent: entry.userAgent,
          referrer: entry.referrer,
          sortOrder: entry.order,
        ),
      );
    }

    final stableKeyPrefix = _hashKey(source.url);
    final summary = await _saveIncoming(
      source: source,
      entries: entries,
      sourceIdPrefix: stableKeyPrefix,
      report: report,
      cancelToken: cancelToken,
    );

    // M3U başlığındaki url-tvg, kaynakta EPG adresi yoksa kullanılır.
    if (playlist.epgUrl != null &&
        (source.epgUrl == null || source.epgUrl!.trim().isEmpty)) {
      await _db.sourceDao.updateSource(id: source.id, epgUrl: playlist.epgUrl);
    }

    var epgCount = 0;
    var epgSkipped = false;
    final effectiveEpg = (source.epgUrl?.trim().isNotEmpty ?? false)
        ? source.epgUrl!.trim()
        : playlist.epgUrl;
    if (includeEpg && effectiveEpg != null && effectiveEpg.isNotEmpty) {
      try {
        epgCount = await _downloadAndSaveEpg(
          source,
          epgUrlOverride: effectiveEpg,
          report: report,
          cancelToken: cancelToken,
        );
      } catch (_) {
        epgSkipped = true;
      }
    } else if (includeEpg) {
      epgSkipped = true;
    }

    return SyncSummary(
      live: summary.live,
      movie: summary.movie,
      series: summary.series,
      episodes: summary.episodes,
      epgProgrammes: epgCount,
      epgSkipped: epgSkipped,
    );
  }

  // ---------------------------------------------------------------------------
  // Xtream senkronizasyonu
  // ---------------------------------------------------------------------------

  Future<SyncSummary> _syncXtream(
    Source source, {
    required void Function(SyncStage, double, [String?]) report,
    required SyncCancelToken cancelToken,
    required bool includeEpg,
  }) async {
    final creds = await credentials.read(source.id);
    if (creds == null) {
      throw const SourceSyncException(
        SyncErrorKind.auth,
        'Kaynak giriş bilgileri bulunamadı.',
      );
    }
    final client = XtreamClient(
      dio: _dio,
      credentials: XtreamCredentials(
        baseUrl: source.url,
        username: creds.username,
        password: creds.password,
      ),
      cancelToken: cancelToken.dio,
    );

    report(SyncStage.connecting, 0.05);
    await client.account();
    cancelToken.throwIfCancelled();

    report(SyncStage.fetching, 0.12, 'live');
    final liveCats = await client.liveCategories();
    cancelToken.throwIfCancelled();
    final liveStreams = await client.liveStreams();
    cancelToken.throwIfCancelled();

    report(SyncStage.fetching, 0.35, 'movie');
    final vodCats = await client.vodCategories();
    cancelToken.throwIfCancelled();
    final vodStreams = await client.vodStreams();
    cancelToken.throwIfCancelled();

    report(SyncStage.fetching, 0.58, 'series');
    final seriesCats = await client.seriesCategories();
    cancelToken.throwIfCancelled();
    final seriesList = await client.seriesList();
    cancelToken.throwIfCancelled();

    report(SyncStage.parsing, 0.72);
    final entries = <_IncomingEntry>[];

    void addCategories(
      List<XtreamCategoryDto> categories,
      CategoryKind kind,
      Set<String> usedCategoryIds,
      Map<String, String> categoryNames,
    ) {
      for (final category in categories) {
        usedCategoryIds.add(category.id);
        categoryNames[category.id] = category.name;
      }
      usedCategoryIds.add('0');
      categoryNames.putIfAbsent('0', () => 'Diğer');
    }

    String categoryName(
      Map<String, String> names,
      String? id, {
      required String fallback,
    }) {
      final name = names[id];
      if (name != null && name.trim().isNotEmpty) return name.trim();
      return fallback;
    }

    // Canlı yayınlar
    final liveCategoryNames = <String, String>{};
    final liveUsed = <String>{};
    addCategories(liveCats, CategoryKind.live, liveUsed, liveCategoryNames);
    for (var i = 0; i < liveStreams.length; i++) {
      final s = liveStreams[i];
      final group = categoryName(
        liveCategoryNames,
        s.categoryId,
        fallback: 'Diğer',
      );
      entries.add(
        _IncomingEntry(
          kind: MediaKind.live,
          stableKey: 'live:${s.streamId}',
          name: s.name,
          groupTitle: group,
          streamRef: s.streamId,
          logo: s.icon,
          tvgId: s.epgChannelId?.trim().toLowerCase(),
          channelNumber: s.num ?? (i + 1),
          sortOrder: s.num ?? (i + 1),
        ),
      );
    }

    // Filmler
    final vodCategoryNames = <String, String>{};
    final vodUsed = <String>{};
    addCategories(vodCats, CategoryKind.movie, vodUsed, vodCategoryNames);
    for (var i = 0; i < vodStreams.length; i++) {
      final s = vodStreams[i];
      final group = categoryName(vodCategoryNames, s.categoryId, fallback: 'Diğer');
      entries.add(
        _IncomingEntry(
          kind: MediaKind.movie,
          stableKey: 'movie:${s.streamId}',
          name: s.name,
          groupTitle: group,
          streamRef: s.streamId,
          logo: s.icon,
          rating: s.rating,
          year: s.year,
          containerExtension: s.containerExtension,
          sortOrder: i,
        ),
      );
    }

    // Diziler
    final seriesCategoryNames = <String, String>{};
    final seriesUsed = <String>{};
    addCategories(seriesCats, CategoryKind.series, seriesUsed, seriesCategoryNames);
    for (var i = 0; i < seriesList.length; i++) {
      final s = seriesList[i];
      final group = categoryName(seriesCategoryNames, s.categoryId, fallback: 'Diğer');
      entries.add(
        _IncomingEntry(
          kind: MediaKind.series,
          stableKey: 'series:${s.seriesId}',
          name: s.name,
          groupTitle: group,
          streamRef: s.seriesId,
          seriesRef: s.seriesId,
          logo: s.cover,
          description: s.plot,
          rating: s.rating,
          year: s.year,
          sortOrder: i,
        ),
      );
    }

    final summary = await _saveIncoming(
      source: source,
      entries: entries,
      sourceIdPrefix: '',
      report: report,
      cancelToken: cancelToken,
    );

    var epgCount = 0;
    var epgSkipped = false;
    if (includeEpg) {
      try {
        epgCount = await _downloadAndSaveEpg(
          source,
          xtreamClient: client,
          report: report,
          cancelToken: cancelToken,
        );
      } catch (_) {
        epgSkipped = true;
      }
    }
    return SyncSummary(
      live: summary.live,
      movie: summary.movie,
      series: summary.series,
      episodes: summary.episodes,
      epgProgrammes: epgCount,
      epgSkipped: epgSkipped,
    );
  }

  // ---------------------------------------------------------------------------
  // Ortak kayıt
  // ---------------------------------------------------------------------------

  Future<SyncSummary> _saveIncoming({
    required Source source,
    required List<_IncomingEntry> entries,
    required String sourceIdPrefix,
    required void Function(SyncStage, double, [String?]) report,
    required SyncCancelToken cancelToken,
  }) async {
    cancelToken.throwIfCancelled();
    // Boş bir yanıt (boş M3U gövdesi, geçici olarak `[]` dönen Xtream listesi)
    // mevcut katalogu silmemelidir. Hiçbir içerik gelmediyse veritabanına
    // dokunmadan hata ver.
    if (entries.isEmpty) {
      throw const SourceSyncException(
        SyncErrorKind.empty,
        'Kaynakta içerik bulunamadı; mevcut katalog korundu.',
      );
    }
    report(SyncStage.saving, 0.8);

    var live = 0;
    var movie = 0;
    var series = 0;
    var episodes = 0;
    final newKeys = <String>{};
    final newKinds = <MediaKind>{for (final entry in entries) entry.kind};
    final existingKeys = await _db.catalogDao.existingStableKeys(source.id);

    await _db.transaction(() async {
      final categoryIds = <String, int>{};
      final categoryOrder = <CategoryKind, int>{};
      final categoryMeta = <int, ({CategoryKind kind, String name, String normalized, bool isAdult})>{};
      final keepCategoryIds = <int>{};
      final companions = <MediaItemsCompanion>[];

      Future<int> categoryIdFor(
        CategoryKind kind,
        String groupName,
        bool adultFromItem,
      ) async {
        final normalized = normalizeSearchText(groupName);
        final key = '${kind.name}|$normalized';
        final cached = categoryIds[key];
        final adult = looksAdult(groupName) || adultFromItem;
        if (cached != null) {
          categoryMeta[cached] = (
            kind: kind,
            name: groupName,
            normalized: normalized,
            isAdult: categoryMeta[cached]!.isAdult || adult,
          );
          return cached;
        }
        final order = categoryOrder[kind] ?? 0;
        categoryOrder[kind] = order + 1;
        final id = await _db.catalogDao.upsertCategory(
          sourceId: source.id,
          kind: kind,
          name: groupName,
          normalizedName: normalized,
          isAdult: adult,
          sortOrder: order,
        );
        categoryIds[key] = id;
        keepCategoryIds.add(id);
        categoryMeta[id] = (
          kind: kind,
          name: groupName,
          normalized: normalized,
          isAdult: adult,
        );
        return id;
      }

      for (final entry in entries) {
        cancelToken.throwIfCancelled();
        final categoryKind = categoryKindFor(entry.kind);
        final isAdult = looksAdult(entry.name) || looksAdult(entry.groupTitle);
        final categoryId = await categoryIdFor(
          categoryKind,
          entry.groupTitle,
          isAdult,
        );
        final itemAdult = isAdult || (categoryMeta[categoryId]?.isAdult ?? false);
        final normalizedName = normalizeSearchText(entry.name);
        newKeys.add('${entry.kind.name}|${entry.stableKey}');
        switch (entry.kind) {
          case MediaKind.live:
            live++;
          case MediaKind.movie:
            movie++;
          case MediaKind.series:
            series++;
          case MediaKind.episode:
            episodes++;
        }
        companions.add(
          MediaItemsCompanion.insert(
            sourceId: source.id,
            categoryId: Value(categoryId),
            kind: entry.kind,
            stableKey: entry.stableKey,
            name: entry.name,
            normalizedName: normalizedName,
            url: Value(entry.url),
            streamRef: Value(entry.streamRef),
            logo: Value(entry.logo),
            description: Value(entry.description),
            groupTitle: Value(entry.groupTitle),
            tvgId: Value(entry.tvgId),
            channelNumber: Value(entry.channelNumber),
            seriesRef: Value(entry.seriesRef),
            year: Value(entry.year),
            rating: Value(entry.rating),
            durationSeconds: Value(entry.durationSeconds),
            containerExtension: Value(entry.containerExtension),
            userAgent: Value(entry.userAgent),
            referrer: Value(entry.referrer),
            sortOrder: Value(entry.sortOrder),
            isAdult: Value(itemAdult),
          ),
        );

        if (companions.length >= 400) {
          cancelToken.throwIfCancelled();
          await _db.catalogDao.upsertMediaBatch(companions);
          companions.clear();
        }
      }
      if (companions.isNotEmpty) {
        await _db.catalogDao.upsertMediaBatch(companions);
      }

      // Kategorilerin yetişkin bayraklarını son duruma göre güncelle.
      for (final meta in categoryMeta.entries) {
        await (_db.update(_db.categories)..where((c) => c.id.equals(meta.key)))
            .write(CategoriesCompanion(isAdult: Value(meta.value.isAdult)));
      }

      // Artık listede olmayan eski içerikleri sil (favoriler cascade ile temizlenir).
      // Anahtar tür bilgisiyle birlikte taşınır: aynı stableKey farklı türde
      // yeniden eklendiyse (M3U'da canlı → film) yeni satır silinmemelidir.
      final staleKeys = <String>[];
      final protectedKinds = <MediaKind>{};
      for (final key in existingKeys) {
        if (newKeys.contains(key)) continue;
        final pipe = key.indexOf('|');
        if (pipe == -1) continue;
        final kind = MediaKind.values.asNameMap()[key.substring(0, pipe)];
        if (kind == null) continue;
        // Dizi bölümleri bu senkronun kapsamında değildir; dizi ayrıntısı
        // açıldığında istek üzerine eklendikleri için burada silinmezler.
        // Ayrıca bir tür bu yanıtta hiç gelmediyse (geçici boş Xtream listesi)
        // mevcut kayıtlar korunur; silmek yerine eski içerik görünür kalır.
        if (kind == MediaKind.episode || !newKinds.contains(kind)) {
          protectedKinds.add(kind);
          continue;
        }
        staleKeys.add(key);
      }
      // Korumalı türlerin kategorileri de silinmemeli; aksi hâlde içerikleri
      // kategorisiz kalırdı.
      for (final kind in protectedKinds) {
        final query = _db.select(_db.categories)
          ..where((c) => c.sourceId.equals(source.id))
          ..where((c) => c.kind.equalsValue(categoryKindFor(kind)));
        final rows = await query.get();
        keepCategoryIds.addAll(rows.map((row) => row.id));
      }
      await _db.catalogDao.deleteMediaByKeys(source.id, staleKeys);
      await _db.catalogDao.deleteCategoriesExcept(source.id, keepCategoryIds);
    });

    return SyncSummary(
      live: live,
      movie: movie,
      series: series,
      episodes: episodes,
      epgProgrammes: 0,
    );
  }

  // ---------------------------------------------------------------------------
  // EPG
  // ---------------------------------------------------------------------------

  /// Kaynağın EPG'sini yeniler ve yazılan program sayısını döner.
  Future<int> refreshEpg(
    int sourceId, {
    SyncProgressCallback? onProgress,
    SyncCancelToken? cancelToken,
  }) async {
    final source = await _db.sourceDao.getById(sourceId);
    if (source == null) {
      throw const SourceSyncException(
        SyncErrorKind.storage,
        'Kaynak bulunamadı.',
      );
    }
    void report(SyncStage stage, double fraction, [String? detail]) {
      onProgress?.call(SyncProgress(stage, fraction: fraction, detail: detail));
    }

    final token = cancelToken ?? SyncCancelToken();
    try {
      if (source.kind == SourceKind.xtream) {
        final creds = await credentials.read(sourceId);
        if (creds == null) {
          throw const SourceSyncException(
            SyncErrorKind.auth,
            'Kaynak giriş bilgileri bulunamadı.',
          );
        }
        final client = XtreamClient(
          dio: _dio,
          credentials: XtreamCredentials(
            baseUrl: source.url,
            username: creds.username,
            password: creds.password,
          ),
          cancelToken: token.dio,
        );
        return await _downloadAndSaveEpg(
          source,
          xtreamClient: client,
          report: report,
          cancelToken: token,
        );
      }
      final epgUrl = source.epgUrl?.trim();
      if (epgUrl == null || epgUrl.isEmpty) {
        throw const SourceSyncException(
          SyncErrorKind.empty,
          'Bu kaynak için EPG adresi tanımlı değil.',
        );
      }
      return await _downloadAndSaveEpg(
        source,
        epgUrlOverride: epgUrl,
        report: report,
        cancelToken: token,
      );
    } on SourceSyncException {
      rethrow;
    } on XtreamException catch (error) {
      throw _mapXtreamError(error);
    } on DioException catch (error) {
      throw _mapDioError(error);
    } catch (error) {
      throw SourceSyncException(
        SyncErrorKind.unknown,
        'EPG güncellenemedi.',
        error,
      );
    }
  }

  Future<int> _downloadAndSaveEpg(
    Source source, {
    String? epgUrlOverride,
    XtreamClient? xtreamClient,
    required void Function(SyncStage, double, [String?]) report,
    required SyncCancelToken cancelToken,
  }) async {
    report(SyncStage.epg, 0.9);
    cancelToken.throwIfCancelled();

    final List<int> bytes;
    final customUrl = epgUrlOverride ?? source.epgUrl?.trim();
    if (customUrl != null && customUrl.isNotEmpty) {
      bytes = await _fetcher.getBytes(customUrl, cancelToken: cancelToken.dio);
    } else if (xtreamClient != null) {
      bytes = await xtreamClient.fetchXmltvBytes();
    } else {
      return 0;
    }
    cancelToken.throwIfCancelled();

    ParsedEpg parsed;
    try {
      parsed = await Isolate.run(() => parseXmltv(decodeXmltvBytes(bytes)));
    } catch (error) {
      throw SourceSyncException(
        SyncErrorKind.parse,
        'EPG içeriği okunamadı.',
        error,
      );
    }
    cancelToken.throwIfCancelled();

    final byChannel = <String, List<EpgProgrammesCompanion>>{};
    for (final p in parsed.programmes) {
      byChannel.putIfAbsent(p.channelId, () => []).add(
        EpgProgrammesCompanion.insert(
          channelId: p.channelId,
          start: p.startUtc,
          end: p.endUtc,
          title: p.title,
          description: Value(p.description),
          category: Value(p.category),
        ),
      );
    }
    await _db.epgDao.replaceForChannels(byChannel);
    return parsed.programmes.length;
  }

  // ---------------------------------------------------------------------------
  // Dizi bölümleri (Xtream, istek üzerine)
  // ---------------------------------------------------------------------------

  /// Bir filmin açıklama, süre, kapak ve puan bilgisini Xtream'den çekip
  /// veritabanına yazar. Açıklama zaten doluysa ağa çıkmaz.
  Future<void> ensureMovieDetails(int movieMediaId, {bool force = false}) async {
    final catalogDao = _db.catalogDao;
    final movie = await catalogDao.getMediaById(movieMediaId);
    if (movie == null || movie.kind != MediaKind.movie) return;
    final hasDescription =
        movie.description != null && movie.description!.trim().isNotEmpty;
    if (!force && hasDescription) return;
    final source = await _db.sourceDao.getById(movie.sourceId);
    if (source == null || source.kind != SourceKind.xtream) return;
    final streamRef = movie.streamRef?.trim();
    if (streamRef == null || streamRef.isEmpty) return;
    final creds = await credentials.read(source.id);
    if (creds == null) return;
    final client = XtreamClient(
      dio: _dio,
      credentials: XtreamCredentials(
        baseUrl: source.url,
        username: creds.username,
        password: creds.password,
      ),
    );
    try {
      final info = await client.vodInfo(streamRef);
      final plot = info.plot?.trim();
      final image = info.movieImage?.trim();
      await (_db.update(_db.mediaItems)..where((m) => m.id.equals(movie.id)))
          .write(
            MediaItemsCompanion(
              description: plot != null && plot.isNotEmpty
                  ? Value(plot)
                  : const Value.absent(),
              logo: image != null && image.isNotEmpty
                  ? Value(image)
                  : const Value.absent(),
              durationSeconds: info.durationSeconds != null
                  ? Value(info.durationSeconds)
                  : const Value.absent(),
              rating: info.rating != null
                  ? Value(info.rating)
                  : const Value.absent(),
              year: info.year != null
                  ? Value(info.year)
                  : const Value.absent(),
              containerExtension: info.containerExtension != null
                  ? Value(info.containerExtension)
                  : const Value.absent(),
            ),
          );
    } on XtreamException catch (error) {
      throw _mapXtreamError(error);
    } on DioException catch (error) {
      throw _mapDioError(error);
    }
  }

  /// Bir dizinin bölümlerini ve açıklamasını Xtream'den çekip veritabanına
  /// yazar. Bölümler ve açıklama zaten varsa ve [force] false ise ağa çıkmaz.
  Future<int> ensureSeriesEpisodes(
    int seriesMediaId, {
    bool force = false,
  }) async {
    final catalogDao = _db.catalogDao;
    final series = await catalogDao.getMediaById(seriesMediaId);
    if (series == null || series.kind != MediaKind.series) {
      throw const SourceSyncException(
        SyncErrorKind.storage,
        'Dizi bulunamadı.',
      );
    }
    final source = await _db.sourceDao.getById(series.sourceId);
    if (source == null) {
      throw const SourceSyncException(
        SyncErrorKind.storage,
        'Kaynak bulunamadı.',
      );
    }
    final seriesRef = series.seriesRef ?? series.streamRef;
    if (seriesRef == null || seriesRef.isEmpty) {
      throw const SourceSyncException(
        SyncErrorKind.parse,
        'Dizi kimliği eksik.',
      );
    }
    if (!force) {
      final existing = await catalogDao.getEpisodes(
        sourceId: series.sourceId,
        seriesRef: seriesRef,
      );
      final hasDescription =
          series.description != null && series.description!.trim().isNotEmpty;
      if (existing.isNotEmpty && hasDescription) return existing.length;
    }
    if (source.kind != SourceKind.xtream) {
      return 0;
    }
    final creds = await credentials.read(source.id);
    if (creds == null) {
      throw const SourceSyncException(
        SyncErrorKind.auth,
        'Kaynak giriş bilgileri bulunamadı.',
      );
    }
    final client = XtreamClient(
      dio: _dio,
      credentials: XtreamCredentials(
        baseUrl: source.url,
        username: creds.username,
        password: creds.password,
      ),
    );
    try {
      final info = await client.seriesInfo(seriesRef);
      // Dizi açıklaması ve kapağı çoğu sunucuda yalnızca ayrıntı yanıtında
      // dolu gelir; seri kaydını bunlarla güncelle.
      final plot = info.plot?.trim();
      final cover = info.cover?.trim();
      await (_db.update(_db.mediaItems)..where((m) => m.id.equals(series.id)))
          .write(
            MediaItemsCompanion(
              description: plot != null && plot.isNotEmpty
                  ? Value(plot)
                  : const Value.absent(),
              logo: cover != null && cover.isNotEmpty
                  ? Value(cover)
                  : const Value.absent(),
              rating: info.rating != null
                  ? Value(info.rating)
                  : const Value.absent(),
              year: info.year != null
                  ? Value(info.year)
                  : const Value.absent(),
            ),
          );
      final companions = <MediaItemsCompanion>[];
      for (final episode in info.episodes) {
        final title = episode.title.trim().isEmpty
            ? 'Bölüm ${episode.episodeNum}'
            : episode.title.trim();
        companions.add(
          MediaItemsCompanion.insert(
            sourceId: source.id,
            categoryId: Value(series.categoryId),
            kind: MediaKind.episode,
            stableKey: 'episode:${episode.id}',
            name: title,
            normalizedName: normalizeSearchText(title),
            streamRef: Value(episode.id),
            logo: Value(episode.image),
            description: Value(episode.plot),
            seriesRef: Value(seriesRef),
            seasonNumber: Value(episode.season),
            episodeNumber: Value(episode.episodeNum),
            rating: Value(episode.rating),
            durationSeconds: Value(episode.durationSeconds),
            containerExtension: Value(episode.containerExtension),
            sortOrder: Value(episode.episodeNum),
            isAdult: Value(series.isAdult),
          ),
        );
      }
      await _db.transaction(() async {
        await catalogDao.upsertMediaBatch(companions);
      });
      return companions.length;
    } on XtreamException catch (error) {
      throw _mapXtreamError(error);
    } on DioException catch (error) {
      throw _mapDioError(error);
    }
  }

  // ---------------------------------------------------------------------------
  // Hata eşleme
  // ---------------------------------------------------------------------------

  SourceSyncException _mapXtreamError(XtreamException error) {
    final kind = switch (error.kind) {
      XtreamErrorKind.auth => SyncErrorKind.auth,
      XtreamErrorKind.network => SyncErrorKind.network,
      XtreamErrorKind.server => SyncErrorKind.network,
      XtreamErrorKind.invalidResponse => SyncErrorKind.parse,
    };
    return SourceSyncException(kind, error.message, error);
  }

  SourceSyncException _mapDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.badResponse:
        final code = error.response?.statusCode ?? 0;
        if (code == 401 || code == 403) {
          return SourceSyncException(
            SyncErrorKind.auth,
            'Sunucu kimlik doğrulamayı reddetti.',
            error,
          );
        }
        return SourceSyncException(
          SyncErrorKind.network,
          'Sunucu hatası ($code).',
          error,
        );
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
        return SourceSyncException(
          SyncErrorKind.cancelled,
          'İşlem iptal edildi.',
          error,
        );
      case DioExceptionType.transformTimeout:
        return SourceSyncException(
          SyncErrorKind.network,
          'Sunucuya bağlanılamadı.',
          error,
        );
    }
  }

  String _hashKey(String value) => sha1.convert(utf8.encode(value)).toString();
}

/// Senkronizasyon öncesi normalize edilmiş içerik satırı.
class _IncomingEntry {
  const _IncomingEntry({
    required this.kind,
    required this.stableKey,
    required this.name,
    required this.groupTitle,
    this.url,
    this.streamRef,
    this.logo,
    this.description,
    this.tvgId,
    this.channelNumber,
    this.seriesRef,
    this.year,
    this.rating,
    this.durationSeconds,
    this.containerExtension,
    this.userAgent,
    this.referrer,
    this.sortOrder = 0,
  });

  final MediaKind kind;
  final String stableKey;
  final String name;
  final String groupTitle;
  final String? url;
  final String? streamRef;
  final String? logo;
  final String? description;
  final String? tvgId;
  final int? channelNumber;
  final String? seriesRef;
  final int? year;
  final double? rating;
  final int? durationSeconds;
  final String? containerExtension;
  final String? userAgent;
  final String? referrer;
  final int sortOrder;
}

/// Yerel M3U dosyasını uygulamanın kalıcı belge klasörüne kopyalar.
class LocalPlaylistImporter {
  const LocalPlaylistImporter();

  Future<String> importFile(String sourcePath, String documentsDir) async {
    final dir = Directory(p.join(documentsDir, 'playlists'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final fileName =
        'playlist_${DateTime.now().millisecondsSinceEpoch}_${p.basename(sourcePath)}';
    final target = File(p.join(dir.path, fileName));
    final source = File(sourcePath);
    await source.copy(target.path);
    return target.path;
  }
}
