import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/core/theme/hstream_theme.dart';
import 'package:hstream/core/widgets/hstream_focus_card.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('HStreamFocusCard dokunmayı iletir', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: HStreamTheme.dark,
        home: Scaffold(
          body: Center(
            child: HStreamFocusCard(
              onTap: () => tapped = true,
              child: const Text('Kart'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Kart'), findsOneWidget);
    await tester.tap(find.text('Kart'));
    expect(tapped, isTrue);
  });

  testWidgets('odaklanan kart 3 px yukarı kayar', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: HStreamTheme.dark,
        home: Scaffold(
          body: HStreamFocusCard(
            focusNode: node,
            onTap: () {},
            child: const Text('Odak'),
          ),
        ),
      ),
    );

    node.requestFocus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final container = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(HStreamFocusCard),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(container.transform!.storage[13], -3.0);
  });

  testWidgets('hareketi azalt açıkken kart kaymaz', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: HStreamTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: HStreamFocusCard(
              focusNode: node,
              onTap: () {},
              child: const Text('Sakin'),
            ),
          ),
        ),
      ),
    );

    node.requestFocus();
    await tester.pump();

    final container = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(HStreamFocusCard),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(container.transform!.storage[13], 0.0);
  });
}
