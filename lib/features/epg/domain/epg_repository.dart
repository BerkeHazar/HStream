import '../../../core/database/app_database.dart';

/// Yayın akışı (EPG) sorguları için domain arayüzü.
abstract interface class EpgRepository {
  /// Belirtilen kanalların [from, to) aralığındaki programları.
  Future<List<EpgProgramme>> getProgrammes(
    Set<String> channelIds,
    DateTime from,
    DateTime to,
  );

  /// Belirtilen kanalların programlarını canlı izler.
  Stream<List<EpgProgramme>> watchProgrammes(
    Set<String> channelIds,
    DateTime from,
    DateTime to,
  );

  Future<int> count();

  Future<void> clearAll();
}
