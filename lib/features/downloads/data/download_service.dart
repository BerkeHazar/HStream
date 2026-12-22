import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/download_dao.dart';
import '../../../core/database/enums.dart';
import '../../../core/network/dio_factory.dart';
import '../../../core/platform/native_bridge.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../../player/domain/player_service.dart';

/// Film ve bölümleri cihaza indirir.
///
/// İndirmeler sırayla yapılır; dosyalar uygulama belgeler klasöründeki
/// `downloads/` dizinine yazılır. Tamamlanan dosya oynatılırken kaynak adresi
/// yerine yerel yol kullanılır.
class DownloadService {
  DownloadService({
    required this._db,
    required this._repository,
    required this._resolver,
  }) : _dio = createHStreamDio();

  final AppDatabase _db;
  final CatalogRepository _repository;
  final PlaybackTrackResolver _resolver;
  final Dio _dio;

  final Map<String, CancelToken> _tokens = {};
  final Map<int, int> _lastNotifiedPercent = {};
  final Map<String, DateTime> _lastDbProgressWrite = {};
  final List<Future<void> Function()> _queue = [];

  /// Aynı anda indirilen dosya sayısı. Sırayla tek dosya yerine iki dosya
  /// indirilir; kuyruk yine sırayla işlenir.
  static const int _maxConcurrent = 2;
  int _activeRuns = 0;
  bool _resumed = false;
  bool _disposed = false;
  bool _notificationPermissionRequested = false;
  bool _notificationsAllowed = false;

  DownloadDao get _dao => _db.downloadDao;

  String _key(int profileId, int mediaId) => '$profileId:$mediaId';

  /// Profildeki indirmeler (en yeni önce).
  Stream<List<Download>> watch(int profileId) => _dao.watchByProfile(profileId);

  /// Uygulama açılışında yarıda kalan indirmeleri kaldığı yerden sürdürür.
  Future<void> resumePending() async {
    if (_resumed || _disposed) return;
    _resumed = true;
    try {
      final pending = await _dao.getPending();
      if (pending.isEmpty) return;
      await _dao.resetInterrupted();
      for (final entry in pending) {
        if (_disposed) return;
        final item = await _repository.getMediaById(entry.mediaId);
        if (item == null) {
          await _dao.deleteEntry(entry.profileId, entry.mediaId);
          continue;
        }
        final file = await _targetFile(item);
        _enqueueRun(entry.profileId, item, file);
      }
    } catch (_) {
      // Sürdürme başarısız olsa da uygulama normal açılır.
    }
  }

  /// İndirmeyi kuyruğa ekler.
  Future<void> enqueue({required int profileId, required MediaItem item}) async {
    if (profileId == 0) return;
    if (item.kind != MediaKind.movie && item.kind != MediaKind.episode) {
      return;
    }
    final existing = await _dao.getEntry(profileId, item.id);
    if (existing != null &&
        (existing.status == DownloadStatus.downloading ||
            existing.status == DownloadStatus.queued)) {
      return;
    }
    if (existing != null &&
        existing.status == DownloadStatus.completed &&
        existing.filePath != null &&
        await File(existing.filePath!).exists()) {
      return;
    }
    if (existing != null) {
      await _dao.deleteEntry(profileId, item.id);
    }
    await _dao.upsert(
      DownloadsCompanion.insert(
        profileId: profileId,
        mediaId: item.id,
        status: DownloadStatus.queued,
      ),
    );
    unawaited(_initNotifications());
    final file = await _targetFile(item);
    _enqueueRun(profileId, item, file);
  }

  /// Bildirim iznini bir kez ister; izin verilmişse aktif indirmeleri bildirir.
  Future<void> _initNotifications() async {
    if (_notificationPermissionRequested || _disposed) return;
    _notificationPermissionRequested = true;
    final allowed = await HStreamNative.requestNotificationPermission();
    if (_disposed) return;
    _notificationsAllowed = allowed;
    if (!allowed) return;
    try {
      final pending = await _dao.getPending();
      for (final entry in pending) {
        final item = await _repository.getMediaById(entry.mediaId);
        if (item != null) {
          _sendProgress(
            entry.mediaId,
            item.name,
            entry.downloadedBytes,
            entry.totalBytes,
            force: true,
          );
        }
      }
    } catch (_) {
      // Bildirim güncellemesi başarısız olsa da indirmeler sürer.
    }
  }

  /// İlerleme bildirimini yüzde değiştikçe günceller.
  void _sendProgress(
    int mediaId,
    String title,
    int received,
    int total, {
    bool force = false,
  }) {
    if (_disposed || !_notificationsAllowed) return;
    final percent = total > 0
        ? ((received / total) * 100).clamp(0, 100).floor()
        : -1;
    if (!force && _lastNotifiedPercent[mediaId] == percent) return;
    _lastNotifiedPercent[mediaId] = percent;
    unawaited(
      HStreamNative.showDownloadProgress(
        id: mediaId,
        title: title,
        percent: percent,
      ),
    );
  }

  void _cancelNotification(int mediaId) {
    _lastNotifiedPercent.remove(mediaId);
    unawaited(HStreamNative.cancelDownloadNotification(mediaId));
  }

  void _enqueueRun(int profileId, MediaItem item, File file) {
    if (_disposed) return;
    _queue.add(() => _run(profileId, item, file));
    _drainQueue();
  }

  /// Kuyruktaki işleri en fazla [_maxConcurrent] eşzamanlı olacak şekilde başlatır.
  void _drainQueue() {
    while (!_disposed && _activeRuns < _maxConcurrent && _queue.isNotEmpty) {
      final job = _queue.removeAt(0);
      _activeRuns++;
      unawaited(
        job().catchError((Object _) {}).whenComplete(() {
          _activeRuns--;
          _drainQueue();
        }),
      );
    }
  }

  Future<void> _run(int profileId, MediaItem item, File file) async {
    if (_disposed) return;
    final entry = await _dao.getEntry(profileId, item.id);
    if (entry == null ||
        entry.status == DownloadStatus.cancelled ||
        entry.status == DownloadStatus.completed) {
      return;
    }
    final key = _key(profileId, item.id);
    final cancel = CancelToken();
    _tokens[key] = cancel;
    final temp = File('${file.path}.part');
    unawaited(_initNotifications());
    try {
      final source = await _resolver.resolve(
        PlaybackTrack(
          mediaId: item.id,
          title: item.name,
          isLive: false,
          directUrl: item.url,
          containerExtension: item.containerExtension,
          profileId: profileId,
        ),
      );
      await _dao.setStatus(
        profileId: profileId,
        mediaId: item.id,
        status: DownloadStatus.downloading,
      );
      _sendProgress(item.id, item.name, 0, 0, force: true);
      final dir = file.parent;
      if (!await dir.exists()) await dir.create(recursive: true);
      if (await temp.exists()) await temp.delete();
      final response = await _dio.download(
        source.url,
        temp.path,
        cancelToken: cancel,
        options: Options(
          headers: source.headers.isEmpty ? null : source.headers,
          receiveTimeout: const Duration(minutes: 30),
          sendTimeout: const Duration(minutes: 2),
        ),
        onReceiveProgress: (received, total) {
          if (_disposed) return;
          final safeTotal = total < 0 ? 0 : total;
          // Veritabanına her parçada yazmak indirmeyi yavaşlatır; saniyede
          // en fazla iki kez güncellenir.
          final now = DateTime.now();
          final last = _lastDbProgressWrite[key];
          if (last == null ||
              now.difference(last) >= const Duration(milliseconds: 500)) {
            _lastDbProgressWrite[key] = now;
            unawaited(
              _dao
                  .updateProgress(
                    profileId: profileId,
                    mediaId: item.id,
                    downloadedBytes: received,
                    totalBytes: safeTotal,
                  )
                  .catchError((Object _) {}),
            );
          }
          _sendProgress(item.id, item.name, received, safeTotal);
        },
      );
      final status = response.statusCode ?? 0;
      if (status < 200 || status >= 300) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          message: 'HTTP $status',
        );
      }
      // İndirme sürerken kayıt silinmiş veya iptal edilmiş olabilir.
      final current = await _dao.getEntry(profileId, item.id);
      if (_disposed ||
          current == null ||
          current.status == DownloadStatus.cancelled) {
        await _deleteQuietly(temp);
        return;
      }
      if (await file.exists()) await file.delete();
      await temp.rename(file.path);
      final size = await file.length();
      await _dao.setStatus(
        profileId: profileId,
        mediaId: item.id,
        status: DownloadStatus.completed,
        filePath: file.path,
        errorMessage: null,
        downloadedBytes: size,
        totalBytes: size,
      );
      _lastNotifiedPercent.remove(item.id);
      unawaited(
        HStreamNative.showDownloadComplete(id: item.id, title: item.name),
      );
    } on DioException catch (error) {
      await _deleteQuietly(temp);
      if (error.type == DioExceptionType.cancel) {
        _cancelNotification(item.id);
        return;
      }
      await _markFailed(profileId, item.id, _errorText(error));
      _cancelNotification(item.id);
    } catch (error) {
      await _deleteQuietly(temp);
      await _markFailed(profileId, item.id, error.toString());
      _cancelNotification(item.id);
    } finally {
      _tokens.remove(key);
      _lastDbProgressWrite.remove(key);
    }
  }

  String _errorText(DioException error) {
    final code = error.response?.statusCode;
    if (code != null) return 'HTTP $code';
    final message = error.message;
    if (message != null && message.isNotEmpty) return message;
    return error.type.name;
  }

  Future<void> _markFailed(int profileId, int mediaId, String message) async {
    if (_disposed) return;
    final entry = await _dao.getEntry(profileId, mediaId);
    if (entry == null || entry.status == DownloadStatus.cancelled) return;
    await _dao.setStatus(
      profileId: profileId,
      mediaId: mediaId,
      status: DownloadStatus.failed,
      errorMessage: message,
    );
  }

  /// Aktif indirmeyi iptal eder; kayıt ve yarım dosya silinir.
  Future<void> cancel(int profileId, int mediaId) async {
    _tokens[_key(profileId, mediaId)]?.cancel('cancelled');
    _cancelNotification(mediaId);
    final entry = await _dao.getEntry(profileId, mediaId);
    if (entry == null) return;
    if (entry.status == DownloadStatus.queued ||
        entry.status == DownloadStatus.downloading) {
      await delete(profileId, mediaId);
    }
  }

  /// İndirmeyi ve dosyasını siler.
  Future<void> delete(int profileId, int mediaId) async {
    _tokens[_key(profileId, mediaId)]?.cancel('deleted');
    _cancelNotification(mediaId);
    final entry = await _dao.getEntry(profileId, mediaId);
    await _dao.deleteEntry(profileId, mediaId);
    if (entry?.filePath != null) {
      await _deleteQuietly(File(entry!.filePath!));
    }
    try {
      final item = await _repository.getMediaById(mediaId);
      if (item != null) {
        final file = await _targetFile(item);
        await _deleteQuietly(file);
        await _deleteQuietly(File('${file.path}.part'));
      }
    } catch (_) {
      // Dosya zaten yoksa sorun değil.
    }
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Silme başarısız olsa da akış devam eder.
    }
  }

  Future<File> _targetFile(MediaItem item) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'downloads'));
    final ext = _extensionFor(item);
    final safeUrl = (item.url ?? '')
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '_');
    final suffix = safeUrl.length > 24
        ? safeUrl.substring(safeUrl.length - 24)
        : safeUrl;
    return File(p.join(dir.path, '${item.id}_$suffix.$ext'));
  }

  String _extensionFor(MediaItem item) {
    final known = item.containerExtension?.trim();
    if (known != null && known.isNotEmpty) {
      final cleaned = known.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
      if (cleaned.isNotEmpty) return cleaned.toLowerCase();
    }
    final raw = item.url;
    if (raw != null) {
      final uri = Uri.tryParse(raw);
      final last = uri?.pathSegments.isNotEmpty == true
          ? uri!.pathSegments.last
          : '';
      final dot = last.lastIndexOf('.');
      if (dot > 0 && dot < last.length - 1) {
        final ext = last.substring(dot + 1).toLowerCase();
        if (RegExp(r'^[a-z0-9]{2,5}$').hasMatch(ext)) return ext;
      }
    }
    return 'mp4';
  }

  Future<void> dispose() async {
    _disposed = true;
    for (final token in _tokens.values) {
      token.cancel('dispose');
    }
    _tokens.clear();
  }
}
