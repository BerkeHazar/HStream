import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/download_dao.dart';
import '../../../core/database/enums.dart';
import '../../../core/platform/native_bridge.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../../player/domain/player_service.dart';
import 'segmented_downloader.dart';

/// Film ve bölümleri cihaza indirir.
///
/// İndirmeler sırayla kuyruktan işlenir; aynı anda [_maxConcurrent] indirme
/// çalışır. Her indirme [SegmentedDownloader] ile birden çok
/// bağlantı kullanabilir, kaldığı yerden sürebilir ve verileri tamponlayarak
/// diske yazar. Dosyalar uygulama belgeler klasöründeki `downloads/` dizinine
/// yazılır; tamamlanan dosya oynatılırken kaynak adresi yerine yerel yol
/// kullanılır.
class DownloadService {
  DownloadService({
    required this._db,
    required this._repository,
    required this._resolver,
  });

  final AppDatabase _db;
  final CatalogRepository _repository;
  final PlaybackTrackResolver _resolver;

  final Map<String, SegmentedDownloader> _active = {};

  /// Aynı içerik için ikinci bir indirme başlatılmasını engelleyen işaretler.
  /// `_run` içinde ilk beklemeden önce eklenir, bitince kaldırılır.
  final Set<String> _claimed = <String>{};
  final Map<int, int> _lastNotifiedPercent = {};
  final Map<String, DateTime> _lastDbProgressWrite = {};
  final List<Future<void> Function()> _queue = [];

  /// Aynı anda işlenen indirme sayısı. Her indirme kendi içinde birkaç
  /// bağlantı kullanabildiği için indirmeler sırayla yürütülür; böylece IPTV
  /// hesabının bağlantı sınırı aşılmaz ve sıradaki dosya tüm hızı alır.
  static const int _maxConcurrent = 1;

  /// Veritabanına ilerleme yazma aralığı. İlerleme çubuğu akıcı görünsün
  /// diye saniyede iki kez güncellenir.
  static const Duration _progressWriteInterval = Duration(milliseconds: 500);

  int _activeRuns = 0;
  bool _resumed = false;
  bool _disposed = false;
  bool _keepAliveActive = false;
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
        final file = await _targetFile(item, entry.profileId);
        _enqueueRun(entry.profileId, item, file);
      }
    } catch (_) {
      // Sürdürme başarısız olsa da uygulama normal açılır.
    }
  }

  /// İndirmeyi kuyruğa ekler.
  Future<void> enqueue({
    required int profileId,
    required MediaItem item,
  }) async {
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
    final file = await _targetFile(item, profileId);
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
    _syncKeepAlive();
    _drainQueue();
  }

  /// Kuyruktaki işleri en fazla [_maxConcurrent] eşzamanlı olacak şekilde başlatır.
  void _drainQueue() {
    while (!_disposed && _activeRuns < _maxConcurrent && _queue.isNotEmpty) {
      final job = _queue.removeAt(0);
      _activeRuns++;
      _syncKeepAlive();
      unawaited(
        job().catchError((Object _) {}).whenComplete(() {
          _activeRuns--;
          _drainQueue();
          _syncKeepAlive();
        }),
      );
    }
  }

  /// İndirme varken Android ön plan hizmetini açar, iş bitince kapatır.
  /// Böylece uygulama arka plana alınsa da indirmeler sürer.
  void _syncKeepAlive() {
    if (_disposed) return;
    final hasWork = _queue.isNotEmpty || _activeRuns > 0 || _claimed.isNotEmpty;
    if (hasWork == _keepAliveActive) return;
    _keepAliveActive = hasWork;
    if (hasWork) {
      unawaited(HStreamNative.startDownloadsForeground());
    } else {
      unawaited(HStreamNative.stopDownloadsForeground());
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
    // Çift dokunuşta iki _run başlayabilir; ilk beklemeden önce sahiplen.
    if (_claimed.contains(key)) return;
    _claimed.add(key);
    final downloader = SegmentedDownloader();
    _active[key] = downloader;
    // Tamamlanan dosya önce geçici ada yazılır; kayıt hâlâ geçerliyse asıl
    // dosyaya taşınır. Parçalar `...download.parts` klasöründe tutulur.
    final staged = File('${file.path}.download');
    final partsDir = Directory('${staged.path}.parts');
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
      // Eski sürümden kalan yarım dosya yeni biçimle uyumsuzdur.
      await _deleteQuietly(File('${file.path}.part'));
      await downloader.download(
        url: source.url,
        headers: source.headers,
        outputPath: staged.path,
        isCancelled: () => _disposed || downloader.isCancelled,
        onProgress: (received, total) {
          if (_disposed) return;
          final safeTotal = total < 0 ? 0 : total;
          final now = DateTime.now();
          final last = _lastDbProgressWrite[key];
          if (last == null || now.difference(last) >= _progressWriteInterval) {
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
      // İndirme sürerken kayıt silinmiş veya iptal edilmiş olabilir.
      final current = await _dao.getEntry(profileId, item.id);
      if (_disposed ||
          current == null ||
          current.status == DownloadStatus.cancelled) {
        await _deleteQuietly(staged);
        await _deleteDirQuietly(partsDir);
        return;
      }
      if (await file.exists()) await file.delete();
      await staged.rename(file.path);
      // Yeniden adlandırma sırasında kayıt silinmiş/iptal edilmiş olabilir;
      // bu durumda dosyayı yetim bırakma.
      final afterRename = await _dao.getEntry(profileId, item.id);
      if (_disposed ||
          afterRename == null ||
          afterRename.status == DownloadStatus.cancelled) {
        await _deleteQuietly(file);
        await _deleteDirQuietly(partsDir);
        return;
      }
      final size = await file.length();
      await _deleteDirQuietly(partsDir);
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
    } on DownloadCancelledException {
      // Kullanıcı iptal ettiyse geçici dosyalar silinir. Uygulama kapanırken
      // iptal edildiyse parçalar korunur; açılışta indirme kaldığı yerden sürer.
      if (!_disposed) {
        await _deleteQuietly(staged);
        await _deleteDirQuietly(partsDir);
      }
      _cancelNotification(item.id);
    } on DownloadHttpException catch (error) {
      await _deleteQuietly(staged);
      await _markFailed(profileId, item.id, 'HTTP ${error.statusCode}');
      _cancelNotification(item.id);
    } on DownloadException catch (error) {
      // Parçalar diskte kalır; kullanıcı yeniden denediğinde indirme kaldığı
      // yerden devam eder.
      await _markFailed(profileId, item.id, error.message);
      _cancelNotification(item.id);
    } catch (error) {
      await _markFailed(profileId, item.id, error.toString());
      _cancelNotification(item.id);
    } finally {
      _claimed.remove(key);
      // Bu çalıştırma sırasında aynı anahtar için yeni bir indirme başlamışsa
      // onu haritadan düşürme.
      if (identical(_active[key], downloader)) _active.remove(key);
      _lastDbProgressWrite.remove(key);
      downloader.close();
    }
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
    _active[_key(profileId, mediaId)]?.cancel();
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
    _active[_key(profileId, mediaId)]?.cancel();
    _cancelNotification(mediaId);
    final entry = await _dao.getEntry(profileId, mediaId);
    await _dao.deleteEntry(profileId, mediaId);
    if (entry?.filePath != null) {
      await _deleteQuietly(File(entry!.filePath!));
    }
    try {
      final item = await _repository.getMediaById(mediaId);
      if (item != null) {
        final file = await _targetFile(item, profileId);
        await _cleanupDownloadFiles(file);
      }
    } catch (_) {
      // Dosya zaten yoksa sorun değil.
    }
  }

  /// İndirmeye ait tüm geçici dosyaları (eski `.part`, geçici çıktı ve parça
  /// klasörü) sessizce siler.
  Future<void> _cleanupDownloadFiles(File file) async {
    await _deleteQuietly(file);
    await _deleteQuietly(File('${file.path}.part'));
    await _deleteQuietly(File('${file.path}.download'));
    await _deleteDirQuietly(Directory('${file.path}.download.parts'));
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Silme başarısız olsa da akış devam eder.
    }
  }

  Future<void> _deleteDirQuietly(Directory dir) async {
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {
      // Klasör silinemezse akış devam eder.
    }
  }

  Future<File> _targetFile(MediaItem item, int profileId) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'downloads'));
    final ext = _extensionFor(item);
    final safeUrl = (item.url ?? '').replaceAll(RegExp(r'[^A-Za-z0-9]'), '_');
    final suffix = safeUrl.length > 24
        ? safeUrl.substring(safeUrl.length - 24)
        : safeUrl;
    // Profil kimliği dosya adında: aynı içerik iki profilde indirilirse
    // birbirinin dosyasını silmez veya üzerine yazmaz.
    return File(p.join(dir.path, '${profileId}_${item.id}_$suffix.$ext'));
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
    if (_keepAliveActive) {
      _keepAliveActive = false;
      unawaited(HStreamNative.stopDownloadsForeground());
    }
    for (final downloader in _active.values) {
      downloader.cancel();
    }
    _active.clear();
  }
}
