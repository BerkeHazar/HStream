import 'package:drift/drift.dart';

import '../app_database.dart';
import '../enums.dart';
import '../tables.dart';

part 'source_dao.g.dart';

/// Kaynak işlemleri.
@DriftAccessor(tables: [Sources])
class SourceDao extends DatabaseAccessor<AppDatabase> with _$SourceDaoMixin {
  SourceDao(super.db);

  Stream<List<Source>> watchByProfile(int profileId) {
    return (select(sources)
          ..where((s) => s.profileId.equals(profileId))
          ..orderBy([
            (s) => OrderingTerm.asc(s.sortOrder),
            (s) => OrderingTerm.asc(s.id),
          ]))
        .watch();
  }

  Future<List<Source>> getByProfile(int profileId) {
    return (select(sources)
          ..where((s) => s.profileId.equals(profileId))
          ..orderBy([
            (s) => OrderingTerm.asc(s.sortOrder),
            (s) => OrderingTerm.asc(s.id),
          ]))
        .get();
  }

  Future<Source?> getById(int id) {
    return (select(sources)..where((s) => s.id.equals(id))).getSingleOrNull();
  }

  Future<int> count() async {
    final countExp = sources.id.count();
    final row = await (selectOnly(sources)..addColumns([countExp])).getSingle();
    return row.read(countExp) ?? 0;
  }

  Future<int> create({
    required int profileId,
    required String name,
    required SourceKind kind,
    required String url,
    String? epgUrl,
    String? userAgent,
  }) {
    return into(sources).insert(
      SourcesCompanion.insert(
        profileId: profileId,
        name: name.trim(),
        kind: kind,
        url: url.trim(),
        epgUrl: Value(_nullIfBlank(epgUrl)),
        userAgent: Value(_nullIfBlank(userAgent)),
      ),
    );
  }

  Future<void> updateSource({
    required int id,
    String? name,
    String? url,
    String? epgUrl,
    String? userAgent,
    bool clearEpgUrl = false,
    bool? enabled,
  }) {
    return (update(sources)..where((s) => s.id.equals(id))).write(
      SourcesCompanion(
        name: name == null ? const Value.absent() : Value(name.trim()),
        url: url == null ? const Value.absent() : Value(url.trim()),
        epgUrl: clearEpgUrl
            ? const Value(null)
            : (epgUrl == null
                  ? const Value.absent()
                  : Value(_nullIfBlank(epgUrl))),
        userAgent: userAgent == null
            ? const Value.absent()
            : Value(_nullIfBlank(userAgent)),
        enabled: enabled == null ? const Value.absent() : Value(enabled),
      ),
    );
  }

  Future<void> markSynced(int id, DateTime at) {
    return (update(sources)..where((s) => s.id.equals(id))).write(
      SourcesCompanion(lastSyncedAt: Value(at)),
    );
  }

  Future<void> deleteSource(int id) {
    return (delete(sources)..where((s) => s.id.equals(id))).go();
  }

  /// Hiç senkronize edilmemiş (yarım kalmış) kaynak kayıtlarını siler.
  Future<int> deleteIncomplete() {
    return (delete(sources)..where((s) => s.lastSyncedAt.isNull())).go();
  }

  String? _nullIfBlank(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
