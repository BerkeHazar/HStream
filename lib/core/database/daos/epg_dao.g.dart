// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'epg_dao.dart';

// ignore_for_file: type=lint
mixin _$EpgDaoMixin on DatabaseAccessor<AppDatabase> {
  $EpgProgrammesTable get epgProgrammes => attachedDatabase.epgProgrammes;
  EpgDaoManager get managers => EpgDaoManager(this);
}

class EpgDaoManager {
  final _$EpgDaoMixin _db;
  EpgDaoManager(this._db);
  $$EpgProgrammesTableTableManager get epgProgrammes =>
      $$EpgProgrammesTableTableManager(_db.attachedDatabase, _db.epgProgrammes);
}
