import '../../../core/database/app_database.dart';
import '../domain/epg_repository.dart';

/// [EpgRepository] arayüzünün Drift tabanlı gerçeklemesi.
class DriftEpgRepository implements EpgRepository {
  const DriftEpgRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<EpgProgramme>> getProgrammes(
    Set<String> channelIds,
    DateTime from,
    DateTime to,
  ) => _db.epgDao.getProgrammesForChannels(channelIds, from, to);

  @override
  Stream<List<EpgProgramme>> watchProgrammes(
    Set<String> channelIds,
    DateTime from,
    DateTime to,
  ) => _db.epgDao.watchProgrammesForChannels(channelIds, from, to);

  @override
  Future<int> count() => _db.epgDao.count();

  @override
  Future<void> clearAll() => _db.epgDao.clearAll();
}
