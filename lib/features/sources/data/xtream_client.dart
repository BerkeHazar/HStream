import 'dart:io';
import 'dart:isolate';

import 'package:dio/dio.dart';

import '../../../core/utils/text_encoding.dart';
import 'xtream_models.dart';

/// Xtream bağlantı bilgileri. Parola yalnızca bellekte ve güvenli depoda tutulur.
class XtreamCredentials {
  const XtreamCredentials({
    required this.baseUrl,
    required this.username,
    required this.password,
  });

  final String baseUrl;
  final String username;
  final String password;
}

enum XtreamErrorKind { network, auth, server, invalidResponse }

class XtreamException implements Exception {
  const XtreamException(this.kind, this.message, [this.cause]);

  final XtreamErrorKind kind;
  final String message;
  final Object? cause;

  @override
  String toString() => 'XtreamException($kind): $message';
}

/// Xtream taban adresini normalize eder: şema ekler, sondaki `/` ve
/// `player_api.php` / `xmltv.php` eklerini temizler.
String normalizeXtreamBase(String input) {
  var value = input.trim();
  if (value.isEmpty) return value;
  if (!value.contains('://')) value = 'http://$value';
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return value;
  var path = uri.path;
  final lower = path.toLowerCase();
  for (final suffix in ['/player_api.php', '/xmltv.php', '/get.php']) {
    if (lower.endsWith(suffix)) {
      path = path.substring(0, path.length - suffix.length);
    }
  }
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return uri.replace(path: path, query: null, fragment: null).toString();
}

String _xtreamExt(String? ext, String fallback) {
  final cleaned = (ext ?? '').replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  return cleaned.isEmpty ? fallback : cleaned;
}

/// Xtream canlı yayın adresi üretir (ağ erişimi gerektirmez).
String buildXtreamLiveUrl(
  String baseUrl,
  String username,
  String password,
  String streamId, {
  String extension = 'ts',
}) {
  final user = Uri.encodeComponent(username);
  final pass = Uri.encodeComponent(password);
  return '${normalizeXtreamBase(baseUrl)}/live/$user/$pass/$streamId.${_xtreamExt(extension, 'ts')}';
}

/// Xtream film adresi üretir.
String buildXtreamMovieUrl(
  String baseUrl,
  String username,
  String password,
  String streamId, {
  String? extension,
}) {
  final user = Uri.encodeComponent(username);
  final pass = Uri.encodeComponent(password);
  return '${normalizeXtreamBase(baseUrl)}/movie/$user/$pass/$streamId.${_xtreamExt(extension, 'mp4')}';
}

/// Xtream dizi bölümü adresi üretir.
String buildXtreamEpisodeUrl(
  String baseUrl,
  String username,
  String password,
  String episodeId, {
  String? extension,
}) {
  final user = Uri.encodeComponent(username);
  final pass = Uri.encodeComponent(password);
  return '${normalizeXtreamBase(baseUrl)}/series/$user/$pass/$episodeId.${_xtreamExt(extension, 'mp4')}';
}

/// Xtream Codes API istemcisi.
///
/// Ağır JSON ayrıştırma işleri isolate içinde yapılır. Hata türleri
/// [XtreamException] ile anlamlı biçimde raporlanır.
class XtreamClient {
  XtreamClient({
    required this._dio,
    required XtreamCredentials credentials,
    this.cancelToken,
  }) :
       credentials = XtreamCredentials(
         baseUrl: normalizeXtreamBase(credentials.baseUrl),
         username: credentials.username,
         password: credentials.password,
       );

  final Dio _dio;
  final XtreamCredentials credentials;

  /// Verilirse ağ istekleri bu belirteçle iptal edilebilir.
  final CancelToken? cancelToken;

  String get _encodedUser => Uri.encodeComponent(credentials.username);
  String get _encodedPass => Uri.encodeComponent(credentials.password);

  /// Canlı yayın URL'si (varsayılan `.ts`; HLS `.m3u8` da desteklenir).
  String liveUrl(String streamId, {String extension = 'ts'}) => buildXtreamLiveUrl(
    credentials.baseUrl,
    credentials.username,
    credentials.password,
    streamId,
    extension: extension,
  );

  /// Film URL'si.
  String movieUrl(String streamId, {String? extension}) => buildXtreamMovieUrl(
    credentials.baseUrl,
    credentials.username,
    credentials.password,
    streamId,
    extension: extension,
  );

  /// Dizi bölümü URL'si.
  String episodeUrl(String episodeId, {String? extension}) =>
      buildXtreamEpisodeUrl(
        credentials.baseUrl,
        credentials.username,
        credentials.password,
        episodeId,
        extension: extension,
      );

  /// XMLTV EPG adresi.
  String get xmltvUrl =>
      '${credentials.baseUrl}/xmltv.php?username=$_encodedUser&password=$_encodedPass';

  Future<String> _api(String? action, {Map<String, String>? extra}) async {
    final query = <String, String>{
      'username': credentials.username,
      'password': credentials.password,
      'action': ?action,
      ...?extra,
    };
    try {
      final response = await _dio.get<String>(
        '${credentials.baseUrl}/player_api.php',
        queryParameters: query,
        options: Options(responseType: ResponseType.plain),
        cancelToken: cancelToken,
      );
      final data = response.data;
      if (data == null || data.trim().isEmpty) {
        throw const XtreamException(
          XtreamErrorKind.invalidResponse,
          'Sunucu boş yanıt döndürdü.',
        );
      }
      return data;
    } on DioException catch (error) {
      throw _mapDioError(error);
    }
  }

  XtreamException _mapDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.badResponse:
        final code = error.response?.statusCode ?? 0;
        if (code == 401 || code == 403) {
          return XtreamException(
            XtreamErrorKind.auth,
            'Kimlik doğrulanamadı ($code).',
            error,
          );
        }
        return XtreamException(
          XtreamErrorKind.server,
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
      case DioExceptionType.transformTimeout:
        return XtreamException(
          XtreamErrorKind.network,
          'Sunucuya bağlanılamadı.',
          error,
        );
    }
  }

  Future<T> _parse<T>(String raw, T Function(String) parser) async {
    try {
      return await Isolate.run(() => parser(raw));
    } on FormatException catch (error) {
      throw XtreamException(
        XtreamErrorKind.invalidResponse,
        'Sunucu yanıtı okunamadı.',
        error,
      );
    }
  }

  /// Hesabı doğrular ve bilgilerini döner. Giriş bilgileri yanlışsa
  /// [XtreamErrorKind.auth] fırlatır.
  Future<XtreamAccountDto> account() async {
    final raw = await _api(null);
    final account = await _parse(raw, parseXtreamAccount);
    if (!account.auth) {
      throw const XtreamException(
        XtreamErrorKind.auth,
        'Kullanıcı adı veya şifre hatalı.',
      );
    }
    return account;
  }

  Future<List<XtreamCategoryDto>> liveCategories() async =>
      _parse(await _api('get_live_categories'), parseXtreamCategories);

  Future<List<XtreamLiveStreamDto>> liveStreams() async =>
      _parse(await _api('get_live_streams'), parseXtreamLiveStreams);

  Future<List<XtreamCategoryDto>> vodCategories() async =>
      _parse(await _api('get_vod_categories'), parseXtreamCategories);

  Future<List<XtreamVodStreamDto>> vodStreams() async =>
      _parse(await _api('get_vod_streams'), parseXtreamVodStreams);

  Future<List<XtreamCategoryDto>> seriesCategories() async =>
      _parse(await _api('get_series_categories'), parseXtreamCategories);

  Future<List<XtreamSeriesDto>> seriesList() async =>
      _parse(await _api('get_series'), parseXtreamSeries);

  Future<XtreamSeriesInfoDto> seriesInfo(String seriesId) async {
    final raw = await _api('get_series_info', extra: {'series_id': seriesId});
    return _parse(raw, (text) => parseXtreamSeriesInfo(text, seriesId: seriesId));
  }

  /// Film ayrıntıları (açıklama, süre, kapak, puan).
  Future<XtreamVodInfoDto> vodInfo(String streamId) async {
    final raw = await _api('get_vod_info', extra: {'vod_id': streamId});
    return _parse(raw, parseXtreamVodInfo);
  }

  /// XMLTV EPG dosyasını (gzip olabilir) bayt olarak indirir.
  Future<List<int>> fetchXmltvBytes() async {
    try {
      final response = await _dio.get<List<int>>(
        xmltvUrl,
        options: Options(responseType: ResponseType.bytes),
        cancelToken: cancelToken,
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const XtreamException(
          XtreamErrorKind.invalidResponse,
          'EPG verisi boş.',
        );
      }
      return data;
    } on DioException catch (error) {
      throw _mapDioError(error);
    }
  }
}

/// EPG / M3U gibi düz metin veya bayt indirmeleri için yardımcı indirici.
class HttpFetcher {
  HttpFetcher(this._dio);

  final Dio _dio;

  Future<String> getText(
    String url, {
    String? userAgent,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: userAgent == null ? null : {HttpHeaders.userAgentHeader: userAgent},
      ),
      onReceiveProgress: onProgress,
      cancelToken: cancelToken,
    );
    final data = response.data;
    if (data == null || data.isEmpty) {
      throw const HttpException('Boş yanıt');
    }
    // Sunucu karakter kümesi belirtmese bile Türkçe karakterler korunur.
    return decodeTextBytes(data);
  }

  Future<List<int>> getBytes(String url, {CancelToken? cancelToken}) async {
    final response = await _dio.get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
      cancelToken: cancelToken,
    );
    final data = response.data;
    if (data == null || data.isEmpty) {
      throw const HttpException('Boş yanıt');
    }
    return data;
  }
}
