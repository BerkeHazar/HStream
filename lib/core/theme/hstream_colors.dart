import 'package:material_ui/material_ui.dart';

/// HStream'in tüm renkleri tek yerde toplanır.
///
/// Widget'lar ham `Color` sabiti kullanmaz; renkler yalnızca
/// `context.hstreamColors` (bir [ThemeExtension]) üzerinden okunur.
/// Palet nötr mürekkep zeminler ve tek bir "ekran amberi" vurgusu üzerine
/// kuruludur; [live] rengi yalnızca canlı yayın ve hata durumu içindir.
@immutable
class HStreamColors extends ThemeExtension<HStreamColors> {
  const HStreamColors({
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.accent,
    required this.onAccent,
    required this.text,
    required this.muted,
    required this.live,
    required this.onLive,
    required this.border,
    required this.scrim,
    required this.playerBackground,
    required this.playerSurface,
    required this.disabled,
    required this.track,
  });

  /// Ekran zemini.
  final Color background;

  /// Kart / panel yüzeyi (surface1).
  final Color surface;

  /// Yükseltilmiş ikinci yüzey (surface2).
  final Color surfaceHigh;

  /// Marka vurgusu: odak, seçili durum ve ana eylem.
  final Color accent;

  /// Vurgu üzerindeki metin / simge.
  final Color onAccent;

  /// Ana metin.
  final Color text;

  /// İkincil metin.
  final Color muted;

  /// Yalnızca LIVE rozeti ve hata vurgusu için.
  final Color live;

  /// Canlı renk üzerindeki yazı; açık tonlarda bile koyu kalır.
  final Color onLive;

  /// %8 opaklıkta 1 px kenarlık.
  final Color border;

  /// Modal / overlay karartması.
  final Color scrim;

  /// Oynatıcı zemini (her iki temada koyu).
  final Color playerBackground;

  /// Oynatıcı kontrol paneli zemini.
  final Color playerSurface;

  /// Pasif kontrol rengi.
  final Color disabled;

  /// EPG ızgarası / zaman çizelgesi çizgileri.
  final Color track;

  /// Koyu tema — nötr mürekkep zemin, amber vurgu.
  static const HStreamColors dark = HStreamColors(
    background: Color(0xFF0B0C0E),
    surface: Color(0xFF121417),
    surfaceHigh: Color(0xFF1C1F24),
    accent: Color(0xFFF2B24A),
    onAccent: Color(0xFF17130A),
    text: Color(0xFFEDEFF2),
    muted: Color(0xFF989CA5),
    live: Color(0xFFFF5A36),
    onLive: Color(0xFF160A06),
    border: Color(0x14EDEFF2),
    scrim: Color(0xB30B0C0E),
    playerBackground: Color(0xFF000000),
    playerSurface: Color(0xFF121417),
    disabled: Color(0x59989CA5),
    track: Color(0x1FEDEFF2),
  );

  /// Açık tema — sıcak kâğıt zemin, koyu kehribar vurgu.
  static const HStreamColors light = HStreamColors(
    background: Color(0xFFF5F4F0),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFE9E6DE),
    accent: Color(0xFF8A5A00),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF17181B),
    muted: Color(0xFF62666E),
    live: Color(0xFFE8431F),
    onLive: Color(0xFF160A06),
    border: Color(0x1417181B),
    scrim: Color(0x9917181B),
    playerBackground: Color(0xFF000000),
    playerSurface: Color(0xFF121417),
    disabled: Color(0x5962666E),
    track: Color(0x1F17181B),
  );

  /// Koyu kırmızı tema.
  static const HStreamColors darkRed = HStreamColors(
    background: Color(0xFF130A0C),
    surface: Color(0xFF1B1012),
    surfaceHigh: Color(0xFF27171B),
    accent: Color(0xFFE08A90),
    onAccent: Color(0xFF1A0B0D),
    text: Color(0xFFF3E9EA),
    muted: Color(0xFFB09AA0),
    live: Color(0xFFFF5A36),
    onLive: Color(0xFF160A06),
    border: Color(0x14F3E9EA),
    scrim: Color(0xB3130A0C),
    playerBackground: Color(0xFF000000),
    playerSurface: Color(0xFF121417),
    disabled: Color(0x59B09AA0),
    track: Color(0x24F3E9EA),
  );

  /// Koyu lacivert tema.
  static const HStreamColors darkNavy = HStreamColors(
    background: Color(0xFF080E1A),
    surface: Color(0xFF0E1626),
    surfaceHigh: Color(0xFF17233A),
    accent: Color(0xFF84AEF0),
    onAccent: Color(0xFF07101F),
    text: Color(0xFFE8EEF8),
    muted: Color(0xFF9AABC4),
    live: Color(0xFFFF5A36),
    onLive: Color(0xFF160A06),
    border: Color(0x14E8EEF8),
    scrim: Color(0xB3080E1A),
    playerBackground: Color(0xFF000000),
    playerSurface: Color(0xFF121417),
    disabled: Color(0x599AABC4),
    track: Color(0x24E8EEF8),
  );

  /// Koyu zümrüt tema.
  static const HStreamColors darkEmerald = HStreamColors(
    background: Color(0xFF08130F),
    surface: Color(0xFF0D1B15),
    surfaceHigh: Color(0xFF142A20),
    accent: Color(0xFF79C9A8),
    onAccent: Color(0xFF04110B),
    text: Color(0xFFE6F2EC),
    muted: Color(0xFF97B1A5),
    live: Color(0xFFFF5A36),
    onLive: Color(0xFF160A06),
    border: Color(0x14E6F2EC),
    scrim: Color(0xB308130F),
    playerBackground: Color(0xFF000000),
    playerSurface: Color(0xFF121417),
    disabled: Color(0x5997B1A5),
    track: Color(0x24E6F2EC),
  );

  @override
  HStreamColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceHigh,
    Color? accent,
    Color? onAccent,
    Color? text,
    Color? muted,
    Color? live,
    Color? onLive,
    Color? border,
    Color? scrim,
    Color? playerBackground,
    Color? playerSurface,
    Color? disabled,
    Color? track,
  }) {
    return HStreamColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      live: live ?? this.live,
      onLive: onLive ?? this.onLive,
      border: border ?? this.border,
      scrim: scrim ?? this.scrim,
      playerBackground: playerBackground ?? this.playerBackground,
      playerSurface: playerSurface ?? this.playerSurface,
      disabled: disabled ?? this.disabled,
      track: track ?? this.track,
    );
  }

  @override
  HStreamColors lerp(ThemeExtension<HStreamColors>? other, double t) {
    if (other is! HStreamColors) return this;
    return HStreamColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      live: Color.lerp(live, other.live, t)!,
      onLive: Color.lerp(onLive, other.onLive, t)!,
      border: Color.lerp(border, other.border, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      playerBackground: Color.lerp(playerBackground, other.playerBackground, t)!,
      playerSurface: Color.lerp(playerSurface, other.playerSurface, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
      track: Color.lerp(track, other.track, t)!,
    );
  }
}

/// `context.hstreamColors` kısayolu.
extension HStreamColorsX on BuildContext {
  HStreamColors get hstreamColors =>
      Theme.of(this).extension<HStreamColors>() ?? HStreamColors.dark;
}
