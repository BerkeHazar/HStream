import 'package:drift/drift.dart';

import '../app_database.dart';
import '../enums.dart';
import '../tables.dart';

part 'download_dao.g.dart';

/// Çevrimdışı indirme kayıtları.
@DriftAccessor(tables: [Downloads])
class DownloadDao extends DatabaseAccessor<AppDatabase> with _$DownloadDaoMixin {
  DownloadDao(super.db);

  /// Profildeki tüm indirmeler (en yeni önce).
  Stream<List<Download>> watchByProfile(int profileId) {
    return (select(downloads)
          ..where((d) => d.profileId.equals(profileId))
          ..orderBy([(d) => OrderingTerm.desc(d.createdAt)]))
        .watch();
  }

  Future<List<Download>> getByProfile(int profileId) {
    return (select(downloads)
          ..where((d) => d.profileId.equals(profileId))
          ..orderBy([(d) => OrderingTerm.desc(d.createdAt)]))
        .get();
  }

  Future<Download?> getEntry(int profileId, int mediaId) {
    return (select(downloads)
          ..where(
            (d) => d.profileId.equals(profileId) & d.mediaId.equals(mediaId),
          ))
        .getSingleOrNull();
  }

  /// Bu içerik için tamamlanmış bir indirme var mı? (Yerel oynatma için.)
  ///
  /// [profileId] verilirse yalnızca o profilin indirmesi döner.
  Future<Download?> getCompletedForMedia(int mediaId, {int? profileId}) {
    return (select(downloads)
          ..where(
            (d) =>
                d.mediaId.equals(mediaId) &
                (profileId == null
                    ? const CustomExpression<bool>('1 = 1')
                    : d.profileId.equals(profileId)) &
                d.status.equalsValue(DownloadStatus.completed),
          )
          ..orderBy([(d) => OrderingTerm.desc(d.updatedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> upsert(DownloadsCompanion entry) {
    return into(downloads).insertOnConflictUpdate(entry);
  }

  Future<void> updateProgress({
    required int profileId,
    required int mediaId,
    required int downloadedBytes,
    required int totalBytes,
  }) {
    return (update(downloads)..where(
          (d) => d.profileId.equals(profileId) & d.mediaId.equals(mediaId),
        ))
        .write(
          DownloadsCompanion(
            downloadedBytes: Value(downloadedBytes),
            totalBytes: Value(totalBytes),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> setStatus({
    required int profileId,
    required int mediaId,
    required DownloadStatus status,
    String? filePath,
    String? errorMessage,
    int? downloadedBytes,
    int? totalBytes,
  }) {
    return (update(downloads)..where(
          (d) => d.profileId.equals(profileId) & d.mediaId.equals(mediaId),
        ))
        .write(
          DownloadsCompanion(
            status: Value(status),
            filePath: filePath == null ? const Value.absent() : Value(filePath),
            errorMessage: Value(errorMessage),
            downloadedBytes: downloadedBytes == null
                ? const Value.absent()
                : Value(downloadedBytes),
            totalBytes: totalBytes == null
                ? const Value.absent()
                : Value(totalBytes),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> deleteEntry(int profileId, int mediaId) {
    return (delete(downloads)..where(
          (d) => d.profileId.equals(profileId) & d.mediaId.equals(mediaId),
        ))
        .go();
  }

  /// Kuyrukta bekleyen veya yarıda kalmış indirmeler.
  Future<List<Download>> getPending() {
    return (select(downloads)
          ..where(
            (d) =>
                d.status.equalsValue(DownloadStatus.queued) |
                d.status.equalsValue(DownloadStatus.downloading),
          ))
        .get();
  }

  /// Uygulama kapanmadan yarıda kalan indirmeleri kuyruğa geri alır.
  Future<void> resetInterrupted() {
    return (update(downloads)
          ..where(
            (d) => d.status.equalsValue(DownloadStatus.downloading),
          ))
        .write(
          const DownloadsCompanion(status: Value(DownloadStatus.queued)),
        );
  }
}
