import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/app_preferences.dart';
import 'package:hstream/app/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tema modu adıyla kaydedilir ve bilinmeyen değer sisteme düşer', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = AppPreferences(await SharedPreferences.getInstance());
    expect(prefs.themeMode, AppThemeMode.system);

    for (final mode in [
      AppThemeMode.darkRed,
      AppThemeMode.darkNavy,
      AppThemeMode.darkEmerald,
      AppThemeMode.light,
      AppThemeMode.dark,
    ]) {
      await prefs.setThemeMode(mode);
      expect(prefs.themeMode, mode);
    }

    SharedPreferences.setMockInitialValues({'hs.themeMode': 'bilinmeyen'});
    final unknown = AppPreferences(await SharedPreferences.getInstance());
    expect(unknown.themeMode, AppThemeMode.system);
  });

  test('tampon profili ve diğer oynatıcı ayarları korunur', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = AppPreferences(await SharedPreferences.getInstance());
    expect(prefs.playerSettings.bufferMode, BufferMode.lowLatency);
    expect(prefs.playerSettings.audioDelayMs, 0);

    const settings = PlayerSettings(
      hardwareDecoding: false,
      bufferMode: BufferMode.highStability,
      aspectMode: AspectMode.ratio4x3,
      defaultSpeed: 1.25,
      autoPlayNext: false,
      audioDelayMs: 150,
    );
    await prefs.setPlayerSettings(settings);
    final loaded = prefs.playerSettings;
    expect(loaded.hardwareDecoding, isFalse);
    expect(loaded.bufferMode, BufferMode.highStability);
    expect(loaded.aspectMode, AspectMode.ratio4x3);
    expect(loaded.defaultSpeed, 1.25);
    expect(loaded.autoPlayNext, isFalse);
    expect(loaded.audioDelayMs, 150);

    SharedPreferences.setMockInitialValues({'hs.bufferMode': 'bilinmeyen'});
    final unknown = AppPreferences(await SharedPreferences.getInstance());
    expect(unknown.playerSettings.bufferMode, BufferMode.lowLatency);
  });

  test('hızlı erişim varsayılanları, sırası ve boş seçim korunur', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = AppPreferences(await SharedPreferences.getInstance());
    expect(prefs.quickAccessItems, [
      QuickAccessItem.guide,
      QuickAccessItem.search,
      QuickAccessItem.downloads,
    ]);

    await prefs.setQuickAccessItems([
      QuickAccessItem.series,
      QuickAccessItem.downloads,
      QuickAccessItem.series,
    ]);
    expect(prefs.quickAccessItems, [
      QuickAccessItem.downloads,
      QuickAccessItem.series,
    ]);

    await prefs.setQuickAccessItems(const []);
    expect(prefs.quickAccessItems, isEmpty);
  });

  test('SettingsController hızlı erişimi açar/kapar ve temayı günceller', () async {
    SharedPreferences.setMockInitialValues({});
    final shared = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(shared)],
    );
    addTearDown(container.dispose);

    final controller = container.read(settingsControllerProvider.notifier);
    expect(
      container.read(settingsControllerProvider).quickAccess,
      contains(QuickAccessItem.downloads),
    );

    await controller.toggleQuickAccess(QuickAccessItem.downloads);
    expect(
      container.read(settingsControllerProvider).quickAccess,
      isNot(contains(QuickAccessItem.downloads)),
    );
    expect(
      AppPreferences(shared).quickAccessItems,
      isNot(contains(QuickAccessItem.downloads)),
    );

    await controller.toggleQuickAccess(QuickAccessItem.live);
    expect(
      container.read(settingsControllerProvider).quickAccess,
      contains(QuickAccessItem.live),
    );

    await controller.setThemeMode(AppThemeMode.darkNavy);
    expect(
      container.read(settingsControllerProvider).themeMode,
      AppThemeMode.darkNavy,
    );
    expect(AppPreferences(shared).themeMode, AppThemeMode.darkNavy);
  });
}
