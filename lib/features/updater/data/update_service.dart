import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

/// Güncelleme işlemlerinde oluşabilecek hata türleri.
enum UpdateErrorKind { network, noAsset, verify, io, cancelled, unknown }

class UpdateException implements Exception {
  const UpdateException(this.kind, this.message, [this.cause]);

  final UpdateErrorKind kind;
  final String message;
  final Object? cause;

  @override
  String toString() => 'UpdateException($kind): $message';
}

/// GitHub sürümünden okunan güncelleme bilgisi.
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.tagName,
    required this.notes,
    required this.apkUrl,
    required this.apkSizeBytes,
    required this.htmlUrl,
    this.sha256Url,
  });

  /// `v` öneki olmadan sürüm (ör. `2.1.0`).
  final String version;
  final String tagName;
  final String notes;
  final String apkUrl;
  final int apkSizeBytes;
  final String htmlUrl;

  /// İsteğe bağlı `HStream.apk.sha256` varlığının adresi.
  final String? sha256Url;
}

/// Sürüm dizelerini karşılaştırır: `a > b` ise pozitif, `a < b` ise negatif.
///
/// `v` öneki ve `+build` kısmı yok sayılır; eksik parçalar sıfır sayılır.
/// Ön sürüm etiketleri (`-beta`) aynı sayısal sürümden küçük kabul edilir.
int compareSemver(String a, String b) {
  (List<int>, String?) parse(String raw) {
    var value = raw.trim();
    if (value.startsWith('v') || value.startsWith('V')) {
      value = value.substring(1);
    }
    final plus = value.indexOf('+');
    if (plus >= 0) value = value.substring(0, plus);
    String? pre;
    final dash = value.indexOf('-');
    if (dash >= 0) {
      pre = value.substring(dash + 1);
      value = value.substring(0, dash);
    }
    final parts = value.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    while (parts.length < 3) {
      parts.add(0);
    }
    return (parts, pre);
  }

  final (aParts, aPre) = parse(a);
  final (bParts, bPre) = parse(b);
  for (var i = 0; i < 3; i++) {
    final diff = aParts[i].compareTo(bParts[i]);
    if (diff != 0) return diff;
  }
  if (aPre == bPre) return 0;
  if (aPre == null) return 1;
  if (bPre == null) return -1;
  return aPre.compareTo(bPre);
}

/// GitHub Releases üzerinden güncelleme denetler, indirir ve doğrular.
class UpdateService {
  UpdateService({
    required this._dio,
    this.owner = 'BerkeHazar',
    this.repo = 'HStream',
    this.assetName = 'HStream.apk',
  });

  final Dio _dio;
  final String owner;
  final String repo;
  final String assetName;

  static const String _apiBase = 'https://api.github.com';
  static const int maxApkBytes = 400 * 1024 * 1024;

  /// En son sürümü getirir. [currentVersion] daha yeni ya da eşitse `null`.
  Future<UpdateInfo?> checkForUpdate(String currentVersion) async {
    final Response<dynamic> response;
    try {
      response = await _dio.get<dynamic>(
        '$_apiBase/repos/$owner/$repo/releases/latest',
        options: Options(
          responseType: ResponseType.json,
          headers: const {
            'Accept': 'application/vnd.github+json',
            'X-GitHub-Api-Version': '2022-11-28',
          },
          validateStatus: (status) => status != null && status < 500,
        ),
      );
    } on DioException catch (error) {
      throw UpdateException(
        UpdateErrorKind.network,
        'Could not reach GitHub.',
        error,
      );
    }
    if (response.statusCode != 200 || response.data is! Map) {
      throw UpdateException(
        UpdateErrorKind.network,
        'GitHub returned ${response.statusCode}.',
      );
    }
    final map = Map<String, dynamic>.from(response.data as Map);
    if (map['draft'] == true || map['prerelease'] == true) {
      // En son kararlı sürüm draft/prerelease değildir; yine de koruyucu.
      return null;
    }
    final tag = (map['tag_name'] as String?)?.trim() ?? '';
    if (tag.isEmpty) return null;
    final latestVersion = tag.startsWith('v') || tag.startsWith('V')
        ? tag.substring(1)
        : tag;
    if (compareSemver(latestVersion, currentVersion) <= 0) return null;

    final assets = (map['assets'] as List?) ?? const [];
    Map<String, dynamic>? apk;
    Map<String, dynamic>? checksum;
    for (final raw in assets) {
      if (raw is! Map) continue;
      final asset = Map<String, dynamic>.from(raw);
      final name = asset['name'] as String? ?? '';
      if (name == assetName) apk = asset;
      if (name == '$assetName.sha256') checksum = asset;
    }
    if (apk == null) {
      throw const UpdateException(
        UpdateErrorKind.noAsset,
        'No APK asset in release.',
      );
    }
    final apkUrl = apk['browser_download_url'] as String? ?? '';
    if (apkUrl.isEmpty) {
      throw const UpdateException(
        UpdateErrorKind.noAsset,
        'APK asset has no download URL.',
      );
    }
    return UpdateInfo(
      version: latestVersion,
      tagName: tag,
      notes: (map['body'] as String?)?.trim() ?? '',
      apkUrl: apkUrl,
      apkSizeBytes: (apk['size'] as num?)?.toInt() ?? 0,
      htmlUrl: map['html_url'] as String? ?? '',
      sha256Url: checksum?['browser_download_url'] as String?,
    );
  }

  /// APK'yı [targetPath] dosyasına indirir. Varsa SHA-256 özetini doğrular.
  ///
  /// Dönüş değeri doğrulanmış (veya doğrulanacak özeti olmayan) dosya özetidir.
  Future<String> downloadApk(
    UpdateInfo info, {
    required String targetPath,
    void Function(int received, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    String? expectedHash;
    if (info.sha256Url != null && info.sha256Url!.isNotEmpty) {
      expectedHash = await _fetchChecksum(info.sha256Url!);
    }

    final partFile = File('$targetPath.part');
    if (await partFile.exists()) {
      await partFile.delete();
    }
    final cancelToken = CancelToken();
    try {
      await _dio.download(
        info.apkUrl,
        partFile.path,
        cancelToken: cancelToken,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 5),
          sendTimeout: const Duration(seconds: 30),
        ),
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          if (isCancelled?.call() ?? false) {
            if (!cancelToken.isCancelled) {
              cancelToken.cancel('cancelled');
            }
            return;
          }
          onProgress?.call(received, total > 0 ? total : info.apkSizeBytes);
        },
      );
    } on DioException catch (error) {
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      if (CancelToken.isCancel(error)) {
        throw UpdateException(
          UpdateErrorKind.cancelled,
          'Download cancelled.',
          error,
        );
      }
      throw UpdateException(
        UpdateErrorKind.network,
        'Download failed.',
        error,
      );
    }

    final downloaded = await partFile.length();
    if (downloaded <= 0 || downloaded > maxApkBytes) {
      try {
        await partFile.delete();
      } catch (_) {}
      throw const UpdateException(
        UpdateErrorKind.io,
        'Downloaded file has an unexpected size.',
      );
    }

    final digest = await _sha256OfFile(partFile);
    if (expectedHash != null && expectedHash != digest) {
      try {
        await partFile.delete();
      } catch (_) {}
      throw const UpdateException(
        UpdateErrorKind.verify,
        'Checksum mismatch.',
      );
    }

    final target = File(targetPath);
    if (await target.exists()) {
      await target.delete();
    }
    await partFile.rename(target.path);
    return digest;
  }

  Future<String> _fetchChecksum(String url) async {
    try {
      final response = await _dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      final text = response.data ?? '';
      final match = RegExp(r'[a-fA-F0-9]{64}').firstMatch(text);
      if (match == null) {
        throw const UpdateException(
          UpdateErrorKind.verify,
          'Checksum file is invalid.',
        );
      }
      return match.group(0)!.toLowerCase();
    } on DioException catch (error) {
      throw UpdateException(
        UpdateErrorKind.network,
        'Could not read checksum.',
        error,
      );
    }
  }

  Future<String> _sha256OfFile(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  /// Test / yardımcı: ham JSON yanıtından [UpdateInfo] üretir.
  static Map<String, dynamic>? decodeReleaseBody(String body) {
    final decoded = jsonDecode(body);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
  }
}
