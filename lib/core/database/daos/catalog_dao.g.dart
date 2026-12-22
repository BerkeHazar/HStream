// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_dao.dart';

// ignore_for_file: type=lint
mixin _$CatalogDaoMixin on DatabaseAccessor<AppDatabase> {
  $ProfilesTable get profiles => attachedDatabase.profiles;
  $SourcesTable get sources => attachedDatabase.sources;
  $CategoriesTable get categories => attachedDatabase.categories;
  $MediaItemsTable get mediaItems => attachedDatabase.mediaItems;
  $FavoriteItemsTable get favoriteItems => attachedDatabase.favoriteItems;
  $HistoryEntriesTable get historyEntries => attachedDatabase.historyEntries;
  $ParentalLocksTable get parentalLocks => attachedDatabase.parentalLocks;
  CatalogDaoManager get managers => CatalogDaoManager(this);
}

class CatalogDaoManager {
  final _$CatalogDaoMixin _db;
  CatalogDaoManager(this._db);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db.attachedDatabase, _db.profiles);
  $$SourcesTableTableManager get sources =>
      $$SourcesTableTableManager(_db.attachedDatabase, _db.sources);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$MediaItemsTableTableManager get mediaItems =>
      $$MediaItemsTableTableManager(_db.attachedDatabase, _db.mediaItems);
  $$FavoriteItemsTableTableManager get favoriteItems =>
      $$FavoriteItemsTableTableManager(_db.attachedDatabase, _db.favoriteItems);
  $$HistoryEntriesTableTableManager get historyEntries =>
      $$HistoryEntriesTableTableManager(
        _db.attachedDatabase,
        _db.historyEntries,
      );
  $$ParentalLocksTableTableManager get parentalLocks =>
      $$ParentalLocksTableTableManager(_db.attachedDatabase, _db.parentalLocks);
}
