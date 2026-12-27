import 'package:material_ui/material_ui.dart';

/// Hareket sabitleri ve "hareketi azalt" desteği.
///
/// Tüm geçişler 170–340 ms aralığında ve yumuşak hızlanıp yavaşlayan
/// [curve] eğrisiyle yapılır. Sistemde "hareketi azalt" açıksa süre sıfıra
/// iner, konum değişmez.
class HStreamMotion {
  const HStreamMotion._();

  static const Duration fast = Duration(milliseconds: 170);
  static const Duration standard = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 340);
  static const Duration theme = Duration(milliseconds: 280);
  static const Duration playerControlsFade = Duration(milliseconds: 230);
  static const Duration controlsAutoHide = Duration(seconds: 3);
  static const Duration loaderPulse = Duration(milliseconds: 900);
  static const Duration splashTransition = Duration(milliseconds: 300);

  /// Yumuşak hızlanma ve uzun yavaşlama; ani başlangıç ve duruş yok.
  static const Curve curve = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Hareket azaltma açıkken [base] yerine sıfır döner.
  static Duration of(BuildContext context, Duration base) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : base;
  }

  /// Odaklanan kartın yukarı kayma miktarı; hareket azaltmada sıfır.
  static double lift(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? 0 : 3;

  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);
}

/// Tasarım sistemi sabitleri (yarıçaplar, boşluklar, dokunma hedefleri).
class HStreamTokens {
  const HStreamTokens._();

  static const double radiusCard = 12;
  static const double radiusButton = 10;
  static const double radiusBadge = 6;
  static const double radiusSheet = 16;
  static const double borderWidth = 1;
  static const double focusLift = 3;

  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 24;
  static const double spaceXxl = 32;

  static const double minTouchTarget = 48;
  static const double contentMaxWidth = 1280;
  static const double formMaxWidth = 460;

  /// Tablet eşiği: en kısa kenar 600 dp ve üzeri.
  static const double tabletBreakpoint = 600;

  /// Geniş ekran / TV eşiği.
  static const double wideBreakpoint = 840;
  static const double tvBreakpoint = 1100;
}
