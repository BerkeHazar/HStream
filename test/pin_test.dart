import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppPreferences', () {
    late AppPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = AppPreferences(await SharedPreferences.getInstance());
    });

    test('varsayılan tema sistemdir ve geçerli değerlere sınırlanır', () async {
      expect(prefs.themeMode, AppThemeMode.system);
      await prefs.setThemeMode(AppThemeMode.dark);
      expect(prefs.themeMode, AppThemeMode.dark);
      await prefs.setThemeMode(AppThemeMode.light);
      expect(prefs.themeMode, AppThemeMode.light);
      expect(prefs.localeCode, '');
      await prefs.setLocaleCode('de');
      expect(prefs.localeCode, '');
      await prefs.setLocaleCode('tr');
      expect(prefs.localeCode, 'tr');
    });

    test('PIN tuzlu özet olarak saklanır ve doğrulanır', () async {
      expect(prefs.hasPin(1), isFalse);
      await prefs.setPin(1, '4821');
      expect(prefs.hasPin(1), isTrue);
      expect(prefs.verifyPin(1, '4821'), isTrue);
      expect(prefs.verifyPin(1, '4822'), isFalse);
      expect(prefs.verifyPin(2, '4821'), isFalse);

      // Düz PIN kaydedilmez; tuz ve özet ayrı anahtarlardadır.
      final raw = await SharedPreferences.getInstance();
      for (final key in raw.getKeys()) {
        final value = raw.get(key);
        if (value is String) {
          expect(value, isNot(contains('4821')));
        }
      }

      await prefs.setPin(1, '9999');
      expect(prefs.verifyPin(1, '4821'), isFalse);
      expect(prefs.verifyPin(1, '9999'), isTrue);

      await prefs.clearPin(1);
      expect(prefs.hasPin(1), isFalse);
      expect(prefs.verifyPin(1, '9999'), isFalse);
    });

    test('oynatıcı ayarları gidiş dönüş korunur', () async {
      const settings = PlayerSettings(
        hardwareDecoding: false,
        bufferMode: BufferMode.balanced,
        aspectMode: AspectMode.ratio16x9,
        defaultSpeed: 1.25,
        autoPlayNext: false,
      );
      await prefs.setPlayerSettings(settings);
      final loaded = prefs.playerSettings;
      expect(loaded.hardwareDecoding, isFalse);
      expect(loaded.bufferMode, BufferMode.balanced);
      expect(loaded.aspectMode, AspectMode.ratio16x9);
      expect(loaded.defaultSpeed, 1.25);
      expect(loaded.autoPlayNext, isFalse);
    });

    test('eski sürüm tercihleri temizlenir', () async {
      SharedPreferences.setMockInitialValues({
        'hstream_theme': 'dark',
        'hstream_pin': '1234',
        'hs.keep': 'x',
      });
      final prefs2 = AppPreferences(await SharedPreferences.getInstance());
      final removed = await prefs2.removeLegacyPreferenceKeys();
      expect(removed, 2);
      final raw = await SharedPreferences.getInstance();
      expect(raw.getString('hstream_theme'), isNull);
      expect(raw.getString('hstream_pin'), isNull);
      expect(raw.getString('hs.keep'), 'x');
    });
  });
}
