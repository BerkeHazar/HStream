import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/app_preferences.dart';
import 'package:hstream/core/theme/hstream_colors.dart';
import 'package:hstream/core/theme/hstream_theme.dart';
import 'package:hstream/core/widgets/hstream_common.dart';
import 'package:hstream/core/widgets/hstream_logo.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('HStreamColors', () {
    test('koyu tema renkleri nötr mürekkep ve amber vurgudur', () {
      const c = HStreamColors.dark;
      expect(c.background, const Color(0xFF0B0C0E));
      expect(c.surface, const Color(0xFF121417));
      expect(c.surfaceHigh, const Color(0xFF1C1F24));
      expect(c.accent, const Color(0xFFF2B24A));
      expect(c.onAccent, const Color(0xFF17130A));
      expect(c.text, const Color(0xFFEDEFF2));
      expect(c.muted, const Color(0xFF989CA5));
      expect(c.live, const Color(0xFFFF5A36));
      expect(c.onLive, const Color(0xFF160A06));
    });

    test('açık tema renkleri sıcak kâğıt ve koyu kehribar vurgudur', () {
      const c = HStreamColors.light;
      expect(c.background, const Color(0xFFF5F4F0));
      expect(c.surface, const Color(0xFFFFFFFF));
      expect(c.surfaceHigh, const Color(0xFFE9E6DE));
      expect(c.accent, const Color(0xFF8A5A00));
      expect(c.text, const Color(0xFF17181B));
      expect(c.muted, const Color(0xFF62666E));
      expect(c.live, const Color(0xFFE8431F));
      expect(c.onLive, const Color(0xFF160A06));
    });

    test('vurgu, metin ve durum renkleri her temada okunaklıdır', () {
      double ratio(Color a, Color b) {
        final la = a.computeLuminance();
        final lb = b.computeLuminance();
        final hi = la > lb ? la : lb;
        final lo = la > lb ? lb : la;
        return (hi + 0.05) / (lo + 0.05);
      }

      for (final c in const [
        HStreamColors.dark,
        HStreamColors.light,
        HStreamColors.darkRed,
        HStreamColors.darkNavy,
        HStreamColors.darkEmerald,
      ]) {
        expect(ratio(c.text, c.background), greaterThanOrEqualTo(7));
        expect(ratio(c.muted, c.background), greaterThanOrEqualTo(4.5));
        expect(ratio(c.accent, c.background), greaterThanOrEqualTo(4.5));
        expect(ratio(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
        expect(ratio(c.onLive, c.live), greaterThanOrEqualTo(4.5));
      }
    });

    test('kenarlık %8 opaklıktadır', () {
      expect(HStreamColors.dark.border.a, closeTo(0.08, 0.01));
      expect(HStreamColors.light.border.a, closeTo(0.08, 0.01));
    });

    test('ek koyu temalar ayrı paletlere ve koyu parlaklığa sahiptir', () {
      const extra = [
        HStreamColors.darkRed,
        HStreamColors.darkNavy,
        HStreamColors.darkEmerald,
      ];
      expect(extra.toSet().length, 3);
      for (final palette in extra) {
        expect(palette, isNot(HStreamColors.dark));
        expect(palette.border.a, closeTo(0.08, 0.01));
        expect(palette.background.computeLuminance(), lessThan(0.05));
        expect(palette.text.computeLuminance(), greaterThan(0.6));
      }
      expect(HStreamColors.darkRed.accent, const Color(0xFFE08A90));
      expect(HStreamColors.darkNavy.accent, const Color(0xFF84AEF0));
      expect(HStreamColors.darkEmerald.accent, const Color(0xFF79C9A8));
    });
  });

  group('HStreamTheme.paletteFor', () {
    test('her koyu tema modu kendi paletini, sistem/açık null döner', () {
      final red = HStreamTheme.paletteFor(AppThemeMode.darkRed);
      final navy = HStreamTheme.paletteFor(AppThemeMode.darkNavy);
      final emerald = HStreamTheme.paletteFor(AppThemeMode.darkEmerald);
      final dark = HStreamTheme.paletteFor(AppThemeMode.dark);
      expect(red?.extension<HStreamColors>(), HStreamColors.darkRed);
      expect(navy?.extension<HStreamColors>(), HStreamColors.darkNavy);
      expect(emerald?.extension<HStreamColors>(), HStreamColors.darkEmerald);
      expect(dark?.extension<HStreamColors>(), HStreamColors.dark);
      expect(red?.brightness, Brightness.dark);
      expect(navy?.brightness, Brightness.dark);
      expect(emerald?.brightness, Brightness.dark);
      expect(HStreamTheme.paletteFor(AppThemeMode.system), isNull);
      expect(HStreamTheme.paletteFor(AppThemeMode.light), isNull);
    });
  });

  group('HStreamTheme', () {
    test('koyu ve açık tema doğru parlaklık ve uzantıyı taşır', () {
      final dark = HStreamTheme.dark;
      final light = HStreamTheme.light;
      expect(dark.brightness, Brightness.dark);
      expect(light.brightness, Brightness.light);
      expect(dark.scaffoldBackgroundColor, HStreamColors.dark.background);
      expect(light.scaffoldBackgroundColor, HStreamColors.light.background);
      expect(dark.extension<HStreamColors>(), HStreamColors.dark);
      expect(light.extension<HStreamColors>(), HStreamColors.light);
      expect(dark.textTheme.headlineMedium?.fontFamily, 'BricolageGrotesque');
      expect(dark.textTheme.bodyLarge?.fontFamily, 'InstrumentSans');
      expect(dark.textTheme.bodyLarge?.fontSize, 16);
    });

    testWidgets('tema renkleri ve mono yazı tipi widget ağacında kullanılır', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: HStreamTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                final colors = context.hstreamColors;
                return Column(
                  children: [
                    HStreamLiveBadge(label: 'CANLI'),
                    Text(
                      'HStream',
                      style: hstreamMonoStyle(context, fontSize: 12),
                      key: const Key('mono'),
                    ),
                    HStreamLogo(markSize: 28, wordmarkSize: 20),
                    Text('renk', key: const Key('bg'), style: TextStyle(color: colors.accent)),
                  ],
                );
              },
            ),
          ),
        ),
      );

      final badgeBox = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(HStreamLiveBadge),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = badgeBox.decoration as BoxDecoration;
      expect(decoration.color, HStreamColors.dark.live);

      final mono = tester.widget<Text>(find.byKey(const Key('mono')));
      expect(mono.style?.fontFamily, 'JetBrainsMono');
      expect(mono.style?.fontWeight, FontWeight.w500);

      final bg = tester.widget<Text>(find.byKey(const Key('bg')));
      expect(bg.style?.color, HStreamColors.dark.accent);

      expect(find.text('HStream'), findsWidgets);
      expect(find.byType(HStreamMark), findsOneWidget);
      handle.dispose();
    });
  });
}
