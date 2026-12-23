import 'dart:convert';

import 'package:dio/dio.dart' show Dio;

import '../../../core/storage/secret_store.dart';
import 'xtream_client.dart';

/// Bir kaynağa ait Xtream giriş bilgileri.
class SourceCredentials {
  const SourceCredentials({required this.username, required this.password});

  final String username;
  final String password;
}

/// Xtream kullanıcı adı/şifresini [SecretStore] içinde kaynak kimliğine göre
/// saklar. Veritabanında yalnızca kaynak URL'si ve adı bulunur.
class SourceCredentialsStore {
  const SourceCredentialsStore(this._secrets);

  final SecretStore _secrets;

  static String keyFor(int sourceId) => 'hstream.source.credentials.$sourceId';

  Future<void> save(int sourceId, SourceCredentials credentials) {
    return _secrets.write(
      keyFor(sourceId),
      jsonEncode({
        'username': credentials.username,
        'password': credentials.password,
      }),
    );
  }

  Future<SourceCredentials?> read(int sourceId) async {
    final raw = await _secrets.read(keyFor(sourceId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final username = decoded['username'];
      final password = decoded['password'];
      if (username is! String || password is! String) return null;
      if (username.isEmpty || password.isEmpty) return null;
      return SourceCredentials(username: username, password: password);
    } on FormatException {
      return null;
    }
  }

  Future<void> delete(int sourceId) => _secrets.delete(keyFor(sourceId));
}

/// Kaynak türüne göre oynatma adresini çözer.
///
/// M3U kayıtlarında URL doğrudan veritabanındadır; Xtream kayıtlarında
/// `streamRef` ve kaynak bilgileri kullanılarak URL oynatma anında üretilir.
class SourceUrlResolver {
  const SourceUrlResolver({required this.secrets});

  final SourceCredentialsStore secrets;

  Future<ResolvedStreamUrl> resolve({
    required int sourceId,
    required String sourceBaseUrl,
    required String kind,
    String? directUrl,
    String? streamRef,
    String? containerExtension,
  }) async {
    if (directUrl != null && directUrl.isNotEmpty) {
      return ResolvedStreamUrl(directUrl);
    }
    final credentials = await secrets.read(sourceId);
    if (credentials == null) {
      throw const XtreamException(
        XtreamErrorKind.auth,
        'Kaynak giriş bilgileri bulunamadı.',
      );
    }
    final client = XtreamClient(
      dio: _offlineDio,
      credentials: XtreamCredentials(
        baseUrl: sourceBaseUrl,
        username: credentials.username,
        password: credentials.password,
      ),
    );
    final ref = streamRef ?? '';
    switch (kind) {
      case 'live':
        return ResolvedStreamUrl(client.liveUrl(ref));
      case 'movie':
        return ResolvedStreamUrl(
          client.movieUrl(ref, extension: containerExtension),
        );
      case 'episode':
        return ResolvedStreamUrl(
          client.episodeUrl(ref, extension: containerExtension),
        );
      default:
        throw StateError('Bilinmeyen yayın türü: $kind');
    }
  }
}

class ResolvedStreamUrl {
  const ResolvedStreamUrl(this.url);
  final String url;
}

// URL üretimi için ağ erişimine ihtiyaç yoktur; bu istemci hiç istek atmaz.
final Dio _offlineDio = Dio();
