import 'package:material_ui/material_ui.dart';

import '../../app/app_preferences.dart';
import '../motion/hstream_motion.dart';
import 'hstream_colors.dart';

/// Şeffaf renk — widget'lar ham renk yazmadan bunu kullanır.
const Color hstreamTransparent = Color(0x00000000);

/// HStream tema kurucusu.
///
/// Renkler yalnızca [HStreamColors] uzantısından gelir; gradyan, gölge,
/// parlama ve blur yoktur. Tipografi: başlıklar Bricolage Grotesque,
/// gövde Instrument Sans, sayısal bilgi JetBrains Mono.
class HStreamTheme {
  const HStreamTheme._();

  static const String displayFont = 'BricolageGrotesque';
  static const String bodyFont = 'InstrumentSans';
  static const String monoFont = 'JetBrainsMono';

  // Temalar bir kez kurulur ve paylaşılır. Her ayar değişiminde yeniden
  // üretilirlerse MaterialApp tema değişti sanıp tüm ağacı yeniden kurar ve
  // arayüz takılır.
  static final ThemeData dark = _build(Brightness.dark, HStreamColors.dark);
  static final ThemeData light = _build(Brightness.light, HStreamColors.light);
  static final ThemeData darkRed = _build(
    Brightness.dark,
    HStreamColors.darkRed,
  );
  static final ThemeData darkNavy = _build(
    Brightness.dark,
    HStreamColors.darkNavy,
  );
  static final ThemeData darkEmerald = _build(
    Brightness.dark,
    HStreamColors.darkEmerald,
  );

  /// Açık seçimli koyu tema paleti; sistem / açık tema için `null`.
  static ThemeData? paletteFor(AppThemeMode mode) => switch (mode) {
    AppThemeMode.dark => dark,
    AppThemeMode.darkRed => darkRed,
    AppThemeMode.darkNavy => darkNavy,
    AppThemeMode.darkEmerald => darkEmerald,
    AppThemeMode.system || AppThemeMode.light => null,
  };

  static ThemeData _build(Brightness brightness, HStreamColors c) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.accent,
      onPrimaryContainer: c.onAccent,
      secondary: c.accent,
      onSecondary: c.onAccent,
      secondaryContainer: c.surfaceHigh,
      onSecondaryContainer: c.accent,
      tertiary: c.accent,
      onTertiary: c.onAccent,
      error: c.live,
      onError: c.onLive,
      surface: c.surface,
      onSurface: c.text,
      surfaceContainerLowest: c.background,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceHigh,
      surfaceContainerHighest: c.surfaceHigh,
      onSurfaceVariant: c.muted,
      outline: c.muted,
      outlineVariant: c.border,
      shadow: const Color(0x00000000),
      scrim: c.scrim,
      inverseSurface: c.text,
      onInverseSurface: c.surface,
      inversePrimary: c.accent,
      surfaceTint: const Color(0x00000000),
    );

    final text = _textTheme(c);

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      // Material Symbols Rounded: ince, yuvarlak hatlı varsayılan simgeler.
      iconTheme: IconThemeData(
        color: c.text,
        size: 22,
        weight: 400,
        fill: 0,
        opticalSize: 24,
      ),
      fontFamily: bodyFont,
      textTheme: text,
      primaryTextTheme: text,
      splashFactory: NoSplash.splashFactory,
      highlightColor: const Color(0x00000000),
      hoverColor: const Color(0x00000000),
      focusColor: const Color(0x00000000),
      dividerColor: c.border,
      disabledColor: c.disabled,
      shadowColor: const Color(0x00000000),
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: <ThemeExtension<dynamic>>[c],
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide.none,
    );
    final outlinedShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: c.border, width: 1),
    );
    // Basma geri bildirimi: dokunmatikte düğme yüzeyi belirgin biçimde değişir.
    WidgetStateProperty<Color> pressedOverlay(Color color) =>
        WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) return color;
          return hstreamTransparent;
        });

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.text,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
        iconTheme: IconThemeData(
          color: c.text,
          size: 22,
          weight: 400,
          fill: 0,
          opticalSize: 24,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        shadowColor: const Color(0x00000000),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: c.accent,
              foregroundColor: c.onAccent,
              disabledBackgroundColor: c.surfaceHigh,
              disabledForegroundColor: c.disabled,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              elevation: 0,
              shadowColor: const Color(0x00000000),
              shape: buttonShape,
              textStyle: text.labelLarge?.copyWith(color: c.onAccent),
            ).copyWith(
              overlayColor: pressedOverlay(c.text.withValues(alpha: 0.24)),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              backgroundColor: c.surface,
              foregroundColor: c.text,
              disabledForegroundColor: c.disabled,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: outlinedShape,
              side: BorderSide(color: c.border, width: 1),
              textStyle: text.labelLarge,
            ).copyWith(
              overlayColor: pressedOverlay(c.accent.withValues(alpha: 0.22)),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              foregroundColor: c.accent,
              disabledForegroundColor: c.disabled,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: buttonShape,
              textStyle: text.labelLarge,
            ).copyWith(
              overlayColor: pressedOverlay(c.accent.withValues(alpha: 0.22)),
            ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style:
            IconButton.styleFrom(
              foregroundColor: c.text,
              disabledForegroundColor: c.disabled,
              minimumSize: const Size(48, 48),
              shape: buttonShape,
            ).copyWith(
              overlayColor: pressedOverlay(c.text.withValues(alpha: 0.18)),
            ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: text.bodyLarge?.copyWith(color: c.muted),
        labelStyle: text.bodyMedium?.copyWith(color: c.muted),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: c.accent),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.muted, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
        errorStyle: text.bodySmall?.copyWith(color: c.muted),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: const Color(0x00000000),
        indicatorColor: c.accent.withValues(alpha: 0.16),
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? c.accent : c.muted,
            size: 24,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall!.copyWith(
            color: states.contains(WidgetState.selected) ? c.accent : c.muted,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.accent.withValues(alpha: 0.16),
        selectedIconTheme: IconThemeData(color: c.accent, size: 24),
        unselectedIconTheme: IconThemeData(color: c.muted, size: 24),
        selectedLabelTextStyle: text.labelMedium?.copyWith(
          color: c.accent,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: text.labelMedium?.copyWith(color: c.muted),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.border, width: 1),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: c.muted,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.surfaceHigh,
        contentTextStyle: text.bodyMedium,
        actionTextColor: c.accent,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: c.border, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.surfaceHigh,
        disabledColor: c.surface,
        side: BorderSide(color: c.border, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        labelStyle: text.labelMedium,
        secondaryLabelStyle: text.labelMedium?.copyWith(color: c.text),
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.track,
        circularTrackColor: c.track,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.muted,
        textColor: c.text,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall?.copyWith(color: c.muted),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.border, width: 1),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.surfaceHigh,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: c.border, width: 1),
        ),
        textStyle: text.bodySmall,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.border, width: 1),
        ),
        textStyle: text.bodyMedium,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(6),
        thumbColor: WidgetStatePropertyAll(c.muted.withValues(alpha: 0.4)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: _HStreamPageTransitionsBuilder(),
        },
      ),
    );
  }

  static TextTheme _textTheme(HStreamColors c) {
    final display = TextStyle(
      fontFamily: displayFont,
      fontWeight: FontWeight.w800,
      color: c.text,
      letterSpacing: -0.5,
      height: 1.12,
    );
    final body = TextStyle(
      fontFamily: bodyFont,
      fontWeight: FontWeight.w400,
      color: c.text,
      height: 1.4,
    );
    return TextTheme(
      displayLarge: display.copyWith(fontSize: 44),
      displayMedium: display.copyWith(fontSize: 36),
      displaySmall: display.copyWith(fontSize: 30),
      headlineLarge: display.copyWith(fontSize: 28, letterSpacing: -0.4),
      headlineMedium: display.copyWith(fontSize: 24, letterSpacing: -0.3),
      headlineSmall: display.copyWith(fontSize: 20, letterSpacing: -0.2),
      titleLarge: display.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
      titleMedium: body.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
      titleSmall: body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      bodyLarge: body.copyWith(fontSize: 16),
      bodyMedium: body.copyWith(fontSize: 14),
      bodySmall: body.copyWith(fontSize: 12, color: c.muted),
      labelLarge: body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      labelMedium: body.copyWith(fontSize: 13, fontWeight: FontWeight.w500),
      labelSmall: body.copyWith(fontSize: 11, fontWeight: FontWeight.w500),
    ).apply(bodyColor: c.text, displayColor: c.text);
  }
}

/// Sayısal / teknik metin stili (JetBrains Mono 500).
TextStyle hstreamMonoStyle(
  BuildContext context, {
  double fontSize = 12,
  Color? color,
  FontWeight fontWeight = FontWeight.w500,
}) {
  final c = context.hstreamColors;
  return TextStyle(
    fontFamily: HStreamTheme.monoFont,
    fontWeight: fontWeight,
    fontSize: fontSize,
    color: color ?? c.text,
    fontFeatures: const [FontFeature.tabularFigures()],
    height: 1.3,
  );
}

/// Android varsayılan sayfa geçişi yerine 250 ms yumuşak kaydırma.
class _HStreamPageTransitionsBuilder extends PageTransitionsBuilder {
  const _HStreamPageTransitionsBuilder();

  @override
  Duration get transitionDuration => HStreamMotion.standard;

  @override
  Duration get reverseTransitionDuration => HStreamMotion.fast;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurveTween(curve: HStreamMotion.curve).animate(animation);
    // Yalnızca kaydırma: tam ekran opaklık katmanı düşük güçlü cihazlarda
    // her karede çevrim dışı tampon açıp sayfa geçişini takılmalı yapıyordu.
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.02),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    );
  }
}
