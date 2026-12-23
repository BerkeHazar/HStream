import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tema tercihi. `system` varsayılandır.
///
/// `dark`, `darkRed`, `darkNavy` ve `darkEmerald` koyu paletlerdir; açık tema
/// yalnızca `light` seçeneğidir.
enum AppThemeMode { system, dark, light, darkRed, darkNavy, darkEmerald }

/// Ana ekrandaki hızlı erişim kısayolları.
enum QuickAccessItem { guide, search, downloads, live, movies, series }

/// İçerik listesi düzeni (film / dizi / canlı).
enum AppLayout { grid, list }

/// Oynatıcı tampon profili.
enum BufferMode {
  /// Düşük gecikmeli, hızlı kanal geçişi.
  lowLatency,

  /// Dengeli bellek kullanımı ve akıcı oynatma.
  balanced,

  /// Yavaş veya dalgalı bağlantılar için büyük tampon; daha fazla bellek
  /// kullanır ama takılmayı azaltır.
  highStability,
}

/// Oynatıcıda en boy oranı seçenekleri.
enum AspectMode {
  /// Ekrana sığdır (harfli kutu).
  contain,

  /// Ekranı doldur (kırpar).
  cover,

  /// 16:9 sabit oran.
  ratio16x9,

  /// 4:3 sabit oran.
  ratio4x3,
}

/// Kalıcı oynatma tercihleri.
class PlayerSettings {
  const PlayerSettings({
    this.hardwareDecoding = true,
    this.bufferMode = BufferMode.lowLatency,
    this.aspectMode = AspectMode.contain,
    this.defaultSpeed = 1.0,
    this.autoPlayNext = true,
    this.audioDelayMs = 0,
  });

  /// `auto-safe` (donanım) mı, yazılım (`no`) mı?
  final bool hardwareDecoding;
  final BufferMode bufferMode;
  final AspectMode aspectMode;
  final double defaultSpeed;
  final bool autoPlayNext;

  /// Ses gecikmesi (ms). Artı değer sesi geciktirir, eksi değer öne alır.
  final int audioDelayMs;

  PlayerSettings copyWith({
    bool? hardwareDecoding,
    BufferMode? bufferMode,
    AspectMode? aspectMode,
    double? defaultSpeed,
    bool? autoPlayNext,
    int? audioDelayMs,
  }) {
    return PlayerSettings(
      hardwareDecoding: hardwareDecoding ?? this.hardwareDecoding,
      bufferMode: bufferMode ?? this.bufferMode,
      aspectMode: aspectMode ?? this.aspectMode,
      defaultSpeed: defaultSpeed ?? this.defaultSpeed,
      autoPlayNext: autoPlayNext ?? this.autoPlayNext,
      audioDelayMs: audioDelayMs ?? this.audioDelayMs,
    );
  }
}

/// Uygulama tercihleri (SharedPreferences üzerinde tipli sarmalayıcı).
///
/// Anahtarlar `hs.` önekiyle başlar; böylece eski sürümün `hstream_*`
/// anahtarlarıyla çakışmaz ve eski veriler güvenle temizlenebilir.
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _kTheme = 'hs.themeMode';
  static const _kQuickAccess = 'hs.quickAccess';
  static const _kLocale = 'hs.locale';
  static const _kActiveProfile = 'hs.activeProfileId';
  static const _kHwDecode = 'hs.hwDecode';
  static const _kBufferMode = 'hs.bufferMode';
  static const _kAspectMode = 'hs.aspectMode';
  static const _kSpeed = 'hs.defaultSpeed';
  static const _kAutoPlayNext = 'hs.autoPlayNext';
  static const _kAudioDelay = 'hs.audioDelayMs';
  static const _kHaptics = 'hs.haptics';
  static const _kAnimations = 'hs.animations';
  static const _kLiveLayout = 'hs.liveLayout';
  static const _kMovieLayout = 'hs.movieLayout';
  static const _kSeriesLayout = 'hs.seriesLayout';
  static const _kLegacyCleanup = 'hs.legacyCleanupDone';
  static const _kPinSaltPrefix = 'hs.pinSalt.';
  static const _kPinHashPrefix = 'hs.pinHash.';

  /// Eski sürümün SharedPreferences anahtar öneki.
  static const legacyPrefix = 'hstream_';

  // ---------------------------------------------------------------------------
  // Tema ve dil
  // ---------------------------------------------------------------------------

  AppThemeMode get themeMode {
    final raw = _prefs.getString(_kTheme);
    return AppThemeMode.values.firstWhere(
      (mode) => mode.name == raw,
      orElse: () => AppThemeMode.system,
    );
  }

  Future<void> setThemeMode(AppThemeMode mode) =>
      _prefs.setString(_kTheme, mode.name);

  /// Hızlı erişim kısayolları. Kayıt yoksa varsayılan sıra kullanılır.
  List<QuickAccessItem> get quickAccessItems {
    final raw = _prefs.getString(_kQuickAccess);
    if (raw == null) {
      return const [
        QuickAccessItem.guide,
        QuickAccessItem.search,
        QuickAccessItem.downloads,
      ];
    }
    final selected = raw.split(',').toSet();
    return [
      for (final item in QuickAccessItem.values)
        if (selected.contains(item.name)) item,
    ];
  }

  Future<void> setQuickAccessItems(List<QuickAccessItem> items) {
    final ordered = [
      for (final item in QuickAccessItem.values)
        if (items.contains(item)) item,
    ];
    return _prefs.setString(
      _kQuickAccess,
      ordered.map((item) => item.name).join(','),
    );
  }

  /// Boş string sistem dilini, `tr` / `en` açık seçimi belirtir.
  String get localeCode {
    final raw = _prefs.getString(_kLocale) ?? '';
    return (raw == 'tr' || raw == 'en') ? raw : '';
  }

  Future<void> setLocaleCode(String code) => _prefs.setString(
    _kLocale,
    (code == 'tr' || code == 'en') ? code : '',
  );

  // ---------------------------------------------------------------------------
  // Profil
  // ---------------------------------------------------------------------------

  int? get activeProfileId => _prefs.getInt(_kActiveProfile);

  Future<void> setActiveProfileId(int id) =>
      _prefs.setInt(_kActiveProfile, id);

  // ---------------------------------------------------------------------------
  // Oynatıcı
  // ---------------------------------------------------------------------------

  PlayerSettings get playerSettings => PlayerSettings(
    hardwareDecoding: _prefs.getBool(_kHwDecode) ?? true,
    bufferMode: BufferMode.values.firstWhere(
      (m) => m.name == _prefs.getString(_kBufferMode),
      orElse: () => BufferMode.lowLatency,
    ),
    aspectMode: AspectMode.values.firstWhere(
      (m) => m.name == _prefs.getString(_kAspectMode),
      orElse: () => AspectMode.contain,
    ),
    defaultSpeed: _speedFromString(_prefs.getString(_kSpeed)),
    autoPlayNext: _prefs.getBool(_kAutoPlayNext) ?? true,
    audioDelayMs: (_prefs.getInt(_kAudioDelay) ?? 0).clamp(-2000, 2000),
  );

  /// Dokunsal geri bildirim (varsayılan açık).
  bool get hapticsEnabled => _prefs.getBool(_kHaptics) ?? true;

  Future<void> setHapticsEnabled(bool enabled) =>
      _prefs.setBool(_kHaptics, enabled);

  /// Geçiş animasyonları (varsayılan açık).
  bool get animationsEnabled => _prefs.getBool(_kAnimations) ?? true;

  Future<void> setAnimationsEnabled(bool enabled) =>
      _prefs.setBool(_kAnimations, enabled);

  AppLayout _layout(String key, AppLayout fallback) {
    final raw = _prefs.getString(key);
    return AppLayout.values.firstWhere(
      (layout) => layout.name == raw,
      orElse: () => fallback,
    );
  }

  AppLayout get liveLayout => _layout(_kLiveLayout, AppLayout.list);
  AppLayout get movieLayout => _layout(_kMovieLayout, AppLayout.grid);
  AppLayout get seriesLayout => _layout(_kSeriesLayout, AppLayout.grid);

  Future<void> setLiveLayout(AppLayout layout) =>
      _prefs.setString(_kLiveLayout, layout.name);

  Future<void> setMovieLayout(AppLayout layout) =>
      _prefs.setString(_kMovieLayout, layout.name);

  Future<void> setSeriesLayout(AppLayout layout) =>
      _prefs.setString(_kSeriesLayout, layout.name);

  Future<void> setPlayerSettings(PlayerSettings settings) async {
    await _prefs.setBool(_kHwDecode, settings.hardwareDecoding);
    await _prefs.setString(_kBufferMode, settings.bufferMode.name);
    await _prefs.setString(_kAspectMode, settings.aspectMode.name);
    await _prefs.setString(_kSpeed, settings.defaultSpeed.toString());
    await _prefs.setBool(_kAutoPlayNext, settings.autoPlayNext);
    await _prefs.setInt(_kAudioDelay, settings.audioDelayMs.clamp(-2000, 2000));
  }

  double _speedFromString(String? raw) {
    final parsed = double.tryParse(raw ?? '');
    if (parsed == null) return 1.0;
    return parsed.clamp(0.25, 2.0);
  }

  // ---------------------------------------------------------------------------
  // İlk kurulum
  // ---------------------------------------------------------------------------

  static const _kOnboardingDone = 'hs.onboardingDone';

  bool get onboardingDone => _prefs.getBool(_kOnboardingDone) ?? false;

  Future<void> markOnboardingDone() =>
      _prefs.setBool(_kOnboardingDone, true);

  // ---------------------------------------------------------------------------
  // Eski sürüm temizliği
  // ---------------------------------------------------------------------------

  bool get legacyCleanupDone => _prefs.getBool(_kLegacyCleanup) ?? false;

  Future<void> markLegacyCleanupDone() =>
      _prefs.setBool(_kLegacyCleanup, true);

  /// `hstream_` önekli eski tercihleri kaldırır ve sayısını döner.
  Future<int> removeLegacyPreferenceKeys() async {
    final legacy = _prefs
        .getKeys()
        .where((key) => key.startsWith(legacyPrefix))
        .toList();
    for (final key in legacy) {
      await _prefs.remove(key);
    }
    return legacy.length;
  }

  // ---------------------------------------------------------------------------
  // Ebeveyn PIN'i
  // ---------------------------------------------------------------------------

  bool hasPin(int profileId) =>
      _prefs.getString('$_kPinSaltPrefix$profileId') != null &&
      _prefs.getString('$_kPinHashPrefix$profileId') != null;

  /// PIN'i rastgele tuzla birlikte geri döndürülemez biçimde saklar.
  Future<void> setPin(int profileId, String pin) async {
    final random = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => random.nextInt(256));
    final salt = base64UrlEncode(saltBytes);
    final hash = _hashPin(salt, pin);
    await _prefs.setString('$_kPinSaltPrefix$profileId', salt);
    await _prefs.setString('$_kPinHashPrefix$profileId', hash);
  }

  bool verifyPin(int profileId, String pin) {
    final salt = _prefs.getString('$_kPinSaltPrefix$profileId');
    final expected = _prefs.getString('$_kPinHashPrefix$profileId');
    if (salt == null || expected == null) return false;
    return _constantTimeEquals(_hashPin(salt, pin), expected);
  }

  Future<void> clearPin(int profileId) async {
    await _prefs.remove('$_kPinSaltPrefix$profileId');
    await _prefs.remove('$_kPinHashPrefix$profileId');
  }

  String _hashPin(String salt, String pin) =>
      sha256.convert(utf8.encode('hstream.pin.v1|$salt|$pin')).toString();

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
