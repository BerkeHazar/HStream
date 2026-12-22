import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'profile_dao.g.dart';

/// Profil işlemleri.
@DriftAccessor(
  tables: [Profiles, Sources, FavoriteItems, HistoryEntries, ParentalLocks],
)
class ProfileDao extends DatabaseAccessor<AppDatabase> with _$ProfileDaoMixin {
  ProfileDao(super.db);

  Stream<List<Profile>> watchAll() {
    return (select(profiles)..orderBy([(p) => OrderingTerm.asc(p.id)])).watch();
  }

  Future<List<Profile>> getAll() {
    return (select(profiles)..orderBy([(p) => OrderingTerm.asc(p.id)])).get();
  }

  Future<Profile?> getById(int id) {
    return (select(profiles)..where((p) => p.id.equals(id))).getSingleOrNull();
  }

  Future<int> create(String name) {
    return into(profiles).insert(ProfilesCompanion.insert(name: name.trim()));
  }

  Future<void> rename(int id, String name) {
    return (update(profiles)..where((p) => p.id.equals(id)))
        .write(ProfilesCompanion(name: Value(name.trim())));
  }

  Future<void> deleteProfile(int id) {
    return (delete(profiles)..where((p) => p.id.equals(id))).go();
  }

  /// Profilin kaynak sayısı.
  Future<int> sourceCount(int profileId) async {
    final count = sources.id.count();
    final query = selectOnly(sources)
      ..addColumns([count])
      ..where(sources.profileId.equals(profileId));
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }
}
