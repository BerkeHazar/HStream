import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/database/app_database.dart';
import '../core/database/enums.dart';
import '../core/network/dio_factory.dart';
import '../core/storage/secret_store.dart';
import '../features/catalog/data/drift_catalog_repository.dart';
import '../features/catalog/domain/catalog_repository.dart';
import '../features/epg/data/drift_epg_repository.dart';
import '../features/epg/domain/epg_repository.dart';
import '../features/player/data/media_kit_engine.dart';
import '../features/player/data/media_playback_resolver.dart';
import '../features/player/data/player_engine.dart';
import '../features/player/data/prefs_track_preference_store.dart';
import '../features/player/domain/player_service.dart';
import '../features/player/domain/track_preferences.dart';
import '../features/sources/data/source_credentials.dart';
import '../features/sources/data/source_sync_service.dart';
import '../features/updater/data/update_service.dart';
import 'app_preferences.dart';

// -----------------------------------------------------------------------------
// Altyapı
// -----------------------------------------------------------------------------

/// Açılışta `main` tarafından sağlanır.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider override edilmeli'),
);

/// Açılışta `main` tarafından sağlanır.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider override edilmeli'),
);

final appPreferencesProvider = Provider<AppPreferences>(
  (ref) => AppPreferences(ref.watch(sharedPreferencesProvider)),
);

final secretStoreProvider = Provider<SecretStore>(
  (ref) => SecureSecretStore(),
);

final dioProvider = Provider<Dio>((ref) {
  final dio = createHStreamDio();
  ref.onDispose(() => dio.close(force: true));
  return dio;
});

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => DriftCatalogRepository(ref.watch(databaseProvider)),
);

final epgRepositoryProvider = Provider<EpgRepository>(
  (ref) => DriftEpgRepository(ref.watch(databaseProvider)),
);

final credentialsStoreProvider = Provider<SourceCredentialsStore>(
  (ref) => SourceCredentialsStore(ref.watch(secretStoreProvider)),
);

final syncServiceProvider = Provider<SourceSyncService>(
  (ref) => SourceSyncService(
    db: ref.watch(databaseProvider),
    secrets: ref.watch(secretStoreProvider),
    dio: ref.watch(dioProvider),
  ),
);

final updateServiceProvider = Provider<UpdateService>(
  (ref) => UpdateService(dio: ref.watch(dioProvider)),
);

/// Açılışta bir kez çalışan güncelleme denetimi.
///
/// Sürüm okunamazsa ya da ağ hatasında sessizce `null` döner; hata kullanıcıya
/// gösterilmez. Testler bu sağlayıcıyı sahte bir işlevle değiştirebilir.
typedef LaunchUpdateCheck = Future<UpdateInfo?> Function();

final launchUpdateCheckProvider = Provider<LaunchUpdateCheck>((ref) {
  return () async {
    try {
      final package = await PackageInfo.fromPlatform();
      if (package.version.isEmpty) return null;
      return await ref
          .read(updateServiceProvider)
          .checkForUpdate(package.version);
    } catch (_) {
      return null;
    }
  };
});

/// Oynatma motoru fabrikası. Testler bunu sahte motorla değiştirebilir.
final playerEngineFactoryProvider = Provider<PlayerEngine Function()>((ref) {
  var sequence = 0;
  return () => MediaKitPlayerEngine(id: sequence++);
});

final playbackResolverProvider = Provider<PlaybackTrackResolver>(
  (ref) => MediaPlaybackResolver(
    db: ref.watch(databaseProvider),
    credentials: ref.watch(credentialsStoreProvider),
  ),
);

/// Dizi bazlı ses/altyazı tercihleri (SharedPreferences).
final trackPreferenceStoreProvider = Provider<TrackPreferenceStore>(
  (ref) => PrefsTrackPreferenceStore(ref.watch(sharedPreferencesProvider)),
);

// -----------------------------------------------------------------------------
// Uygulama ayarları (tema, dil, oynatıcı)
// -----------------------------------------------------------------------------

class AppSettingsState {
  const AppSettingsState({
    required this.themeMode,
    required this.localeCode,
    required this.player,
    this.hapticsEnabled = true,
    this.animationsEnabled = true,
    this.liveLayout = AppLayout.list,
    this.movieLayout = AppLayout.grid,
    this.seriesLayout = AppLayout.grid,
    this.quickAccess = const [
      QuickAccessItem.guide,
      QuickAccessItem.search,
      QuickAccessItem.downloads,
    ],
  });

  final AppThemeMode themeMode;

  /// Boş string: sistem dili.
  final String localeCode;
  final PlayerSettings player;

  /// Dokunsal geri bildirim açık mı?
  final bool hapticsEnabled;

  /// Geçiş animasyonları açık mı?
  final bool animationsEnabled;

  /// Liste düzeni tercihleri.
  final AppLayout liveLayout;
  final AppLayout movieLayout;
  final AppLayout seriesLayout;

  /// Ana ekranda gösterilen hızlı erişim kısayolları.
  final List<QuickAccessItem> quickAccess;

  AppSettingsState copyWith({
    AppThemeMode? themeMode,
    String? localeCode,
    PlayerSettings? player,
    bool? hapticsEnabled,
    bool? animationsEnabled,
    AppLayout? liveLayout,
    AppLayout? movieLayout,
    AppLayout? seriesLayout,
    List<QuickAccessItem>? quickAccess,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      localeCode: localeCode ?? this.localeCode,
      player: player ?? this.player,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
      liveLayout: liveLayout ?? this.liveLayout,
      movieLayout: movieLayout ?? this.movieLayout,
      seriesLayout: seriesLayout ?? this.seriesLayout,
      quickAccess: quickAccess ?? this.quickAccess,
    );
  }
}

class SettingsController extends Notifier<AppSettingsState> {
  AppPreferences get _prefs => ref.read(appPreferencesProvider);

  @override
  AppSettingsState build() {
    final prefs = ref.watch(appPreferencesProvider);
    return AppSettingsState(
      themeMode: prefs.themeMode,
      localeCode: prefs.localeCode,
      player: prefs.playerSettings,
      hapticsEnabled: prefs.hapticsEnabled,
      animationsEnabled: prefs.animationsEnabled,
      liveLayout: prefs.liveLayout,
      movieLayout: prefs.movieLayout,
      seriesLayout: prefs.seriesLayout,
      quickAccess: prefs.quickAccessItems,
    );
  }

  Future<void> setQuickAccessItems(List<QuickAccessItem> items) async {
    await _prefs.setQuickAccessItems(items);
    state = state.copyWith(quickAccess: _prefs.quickAccessItems);
  }

  Future<void> toggleQuickAccess(QuickAccessItem item) async {
    final current = [...state.quickAccess];
    if (current.contains(item)) {
      current.remove(item);
    } else {
      current.add(item);
    }
    await setQuickAccessItems(current);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    await _prefs.setHapticsEnabled(enabled);
    state = state.copyWith(hapticsEnabled: enabled);
  }

  Future<void> setAnimationsEnabled(bool enabled) async {
    await _prefs.setAnimationsEnabled(enabled);
    state = state.copyWith(animationsEnabled: enabled);
  }

  Future<void> setLiveLayout(AppLayout layout) async {
    await _prefs.setLiveLayout(layout);
    state = state.copyWith(liveLayout: layout);
  }

  Future<void> setMovieLayout(AppLayout layout) async {
    await _prefs.setMovieLayout(layout);
    state = state.copyWith(movieLayout: layout);
  }

  Future<void> setSeriesLayout(AppLayout layout) async {
    await _prefs.setSeriesLayout(layout);
    state = state.copyWith(seriesLayout: layout);
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _prefs.setThemeMode(mode);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setLocaleCode(String code) async {
    if (code != '' && code != 'tr' && code != 'en') return;
    await _prefs.setLocaleCode(code);
    state = state.copyWith(localeCode: code);
  }

  Future<void> updatePlayerSettings(PlayerSettings settings) async {
    await _prefs.setPlayerSettings(settings);
    state = state.copyWith(player: settings);
  }
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettingsState>(
      SettingsController.new,
    );

// -----------------------------------------------------------------------------
// Aktif profil
// -----------------------------------------------------------------------------

class ActiveProfileController extends Notifier<int?> {
  @override
  int? build() {
    return ref.watch(appPreferencesProvider).activeProfileId;
  }

  Future<void> select(int profileId) async {
    await ref.read(appPreferencesProvider).setActiveProfileId(profileId);
    state = profileId;
  }

  /// Silinen profil aktifse ilk profile döner.
  Future<void> ensureValid() async {
    final profiles = await ref.read(databaseProvider).profileDao.getAll();
    if (profiles.isEmpty) return;
    final current = state;
    final stillExists = profiles.any((p) => p.id == current);
    if (!stillExists) {
      await select(profiles.first.id);
    }
  }
}

final activeProfileIdProvider =
    NotifierProvider<ActiveProfileController, int?>(ActiveProfileController.new);

final profilesProvider = StreamProvider<List<Profile>>(
  (ref) => ref.watch(databaseProvider).profileDao.watchAll(),
);

final activeProfileProvider = Provider<Profile?>((ref) {
  final id = ref.watch(activeProfileIdProvider);
  final profiles = ref.watch(profilesProvider).value ?? const <Profile>[];
  for (final profile in profiles) {
    if (profile.id == id) return profile;
  }
  return profiles.isEmpty ? null : profiles.first;
});

// -----------------------------------------------------------------------------
// Kaynaklar ve katalog akışları
// -----------------------------------------------------------------------------

final sourcesStreamProvider = StreamProvider.family<List<Source>, int>(
  (ref, profileId) =>
      ref.watch(databaseProvider).sourceDao.watchByProfile(profileId),
);

/// Kilitliler dahil tüm kategoriler (kilitli olanlar arayüzde ayrı işaretlenir).
final allCategoriesStreamProvider =
    StreamProvider.family<
      List<Category>,
      ({int profileId, CategoryKind kind})
    >(
      (ref, arg) => ref
          .watch(catalogRepositoryProvider)
          .watchCategories(arg.profileId, arg.kind, hideLocked: false),
    );

/// Yalnızca kilitli olmayan kategoriler (kilit ekranı / seçim listeleri için).
final unlockedCategoriesStreamProvider =
    StreamProvider.family<
      List<Category>,
      ({int profileId, CategoryKind kind})
    >(
      (ref, arg) => ref
          .watch(catalogRepositoryProvider)
          .watchCategories(arg.profileId, arg.kind, hideLocked: true),
    );

final favoriteIdsStreamProvider = StreamProvider.family<Set<int>, int>(
  (ref, profileId) =>
      ref.watch(catalogRepositoryProvider).watchFavoriteIds(profileId),
);

final lockedCategoryIdsStreamProvider = StreamProvider.family<Set<int>, int>(
  (ref, profileId) =>
      ref.watch(catalogRepositoryProvider).watchLockedCategoryIds(profileId),
);

/// Katalogdaki her değişiklikte artan sayaç. Her olay farklı bir sayı
/// taşıdığı için bağımlı sağlayıcılar her seferinde tazelenir.
final catalogChangesProvider = StreamProvider<int>((ref) {
  var revision = 0;
  return ref.watch(catalogRepositoryProvider).watchChanges().map((_) => ++revision);
});

/// EPG program tablosundaki her değişiklikte artan sayaç (yayın akışı ekranı
/// ve "şimdi/sırada" sorguları bu saate göre tazelenir).
final epgVersionProvider = StreamProvider<int>(
  (ref) => ref
      .watch(databaseProvider)
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          ref.watch(databaseProvider).epgProgrammes,
        ]),
      )
      .map((_) => DateTime.now().microsecondsSinceEpoch),
);

/// Zamana bağlı sorguları (şimdi / sırada) tazelemek için dakikalık saat.
final minuteTickProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream<void>.periodic(
    const Duration(minutes: 1),
  ).map((_) => DateTime.now());
});

// -----------------------------------------------------------------------------
// Ebeveyn denetimi
// -----------------------------------------------------------------------------

/// PIN değiştiğinde artan sürüm; `hasPinProvider` buna abone olur.
class PinRevisionController extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final pinRevisionProvider = NotifierProvider<PinRevisionController, int>(
  PinRevisionController.new,
);

final hasPinProvider = Provider<bool>((ref) {
  final profileId = ref.watch(activeProfileIdProvider);
  ref.watch(pinRevisionProvider);
  if (profileId == null) return false;
  return ref.watch(appPreferencesProvider).hasPin(profileId);
});

/// Bu oturumda PIN ile açılmış kategori kimlikleri. Profil değişince sıfırlanır.
class ParentalUnlockedController extends Notifier<Set<int>> {
  @override
  Set<int> build() {
    ref.watch(activeProfileIdProvider);
    return const <int>{};
  }

  void unlock(int categoryId) {
    if (state.contains(categoryId)) return;
    state = {...state, categoryId};
  }

  void unlockAll(Iterable<int> categoryIds) {
    state = {...state, ...categoryIds};
  }

  void relock() => state = const <int>{};
}

final parentalUnlockedProvider =
    NotifierProvider<ParentalUnlockedController, Set<int>>(
      ParentalUnlockedController.new,
    );

/// Cihaz Android TV / Google TV ise true. Açılışta yerel kanaldan okunur.
/// TV'de yan menü geniş görünür ve odak ilk öğeye verilir.
class IsTvDeviceController extends Notifier<bool> {
  @override
  bool build() => false;

  void setTv(bool value) => state = value;
}

final isTvDeviceProvider =
    NotifierProvider<IsTvDeviceController, bool>(IsTvDeviceController.new);

/// Arayüzde gizlenmesi gereken kategori kimlikleri (kilitli ve bu oturumda
/// açılmamış olanlar).
final hiddenCategoryIdsProvider = Provider<Set<int>>((ref) {
  final profileId = ref.watch(activeProfileIdProvider);
  if (profileId == null) return const <int>{};
  final locked =
      ref.watch(lockedCategoryIdsStreamProvider(profileId)).value ??
      const <int>{};
  final unlocked = ref.watch(parentalUnlockedProvider);
  return locked.difference(unlocked);
});

/// Ebeveyn kilidi listesi henüz yüklenmediyse ya da okunamadıysa true.
///
/// Kategori kimlikleri bilinemediği için arayüz bu durumda yetişkin işaretli
/// içeriği temkinli biçimde gizler (fail-closed); kilit bilgisi gelince normal
/// süzme devam eder.
final parentalLockUnknownProvider = Provider<bool>((ref) {
  final profileId = ref.watch(activeProfileIdProvider);
  if (profileId == null) return false;
  return !ref.watch(lockedCategoryIdsStreamProvider(profileId)).hasValue;
});
