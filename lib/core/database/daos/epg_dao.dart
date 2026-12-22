import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'epg_dao.g.dart';

/// EPG programları için sorgular.
///
/// EPG verisi XMLTV dosyasındaki kanallar için yenilenir; kanal kimlikleri
/// küçük harfe çevrilmiş XMLTV `channel/@id` değerleridir.
@DriftAccessor(tables: [EpgProgrammes])
class EpgDao extends DatabaseAccessor<AppDatabase> with _$EpgDaoMixin {
  EpgDao(super.db);

  /// Yeni EPG verisinde bulunan kanalların eski programlarını silip yeni
  /// programları yazar. Başka kaynaklara ait kanalların verisi korunur.
  Future<void> replaceForChannels(
    Map<String, List<EpgProgrammesCompanion>> byChannel,
  ) async {
    if (byChannel.isEmpty) return;
    await transaction(() async {
      final ids = byChannel.keys.toList();
      for (var i = 0; i < ids.length; i += 400) {
        final chunk = ids.sublist(
          i,
          i + 400 > ids.length ? ids.length : i + 400,
        );
        await (delete(epgProgrammes)
              ..where((p) => p.channelId.isIn(chunk)))
            .go();
      }
      await batch((b) {
        for (final rows in byChannel.values) {
          for (final row in rows) {
            b.insert(epgProgrammes, row, mode: InsertMode.insertOrIgnore);
          }
        }
      });
    });
  }

  /// Belirtilen kanalların [from, to) aralığındaki programlarını izler.
  Stream<List<EpgProgramme>> watchProgrammesForChannels(
    Set<String> channelIds,
    DateTime from,
    DateTime to,
  ) {
    if (channelIds.isEmpty) return Stream.value(const []);
    final query = select(epgProgrammes)
      ..where(
        (p) =>
            p.channelId.isIn(channelIds) &
            p.end.isBiggerThanValue(from) &
            p.start.isSmallerThanValue(to),
      )
      ..orderBy([
        (p) => OrderingTerm.asc(p.channelId),
        (p) => OrderingTerm.asc(p.start),
      ]);
    return query.watch();
  }

  Future<List<EpgProgramme>> getProgrammesForChannels(
    Set<String> channelIds,
    DateTime from,
    DateTime to,
  ) async {
    if (channelIds.isEmpty) return const [];
    final result = <EpgProgramme>[];
    final ids = channelIds.toList();
    // SQLite parametre sınırına takılmamak için parçalı sorgu.
    for (var i = 0; i < ids.length; i += 400) {
      final chunk = ids.sublist(i, i + 400 > ids.length ? ids.length : i + 400);
      final query = select(epgProgrammes)
        ..where(
          (p) =>
              p.channelId.isIn(chunk) &
              p.end.isBiggerThanValue(from) &
              p.start.isSmallerThanValue(to),
        )
        ..orderBy([
          (p) => OrderingTerm.asc(p.channelId),
          (p) => OrderingTerm.asc(p.start),
        ]);
      result.addAll(await query.get());
    }
    return result;
  }

  Future<int> count() async {
    final countExp = epgProgrammes.id.count();
    final row =
        await (selectOnly(epgProgrammes)..addColumns([countExp])).getSingle();
    return row.read(countExp) ?? 0;
  }

  Future<void> clearAll() => delete(epgProgrammes).go();
}
