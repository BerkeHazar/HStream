import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/core/theme/hstream_theme.dart';
import 'package:hstream/core/widgets/hstream_focus_card.dart';
import 'package:hstream/core/widgets/hstream_text_field.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('klavye kapanınca odak metin kutusunda kalır', (tester) async {
    final focus = HStreamInputFocusNode(debugLabel: 'test');
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: HStreamTheme.dark,
        home: Scaffold(
          body: HStreamTextField(
            focusNode: focus,
            decoration: const InputDecoration(labelText: 'Ara'),
          ),
        ),
      ),
    );

    focus.requestFocus();
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    // Android TV'de sistem klavyesi kapanınca EditableText bu çağrıyı yapar.
    focus.unfocus();
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(focus.hasFocus, isFalse);
  });

  testWidgets('kumandayla aşağı basınca metin kutusundan düğmeye geçilir', (
    tester,
  ) async {
    final input = HStreamInputFocusNode(debugLabel: 'input');
    final button = FocusNode(debugLabel: 'button');
    addTearDown(input.dispose);
    addTearDown(button.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: HStreamTheme.dark,
        home: Scaffold(
          body: Column(
            children: [
              HStreamTextField(
                focusNode: input,
                decoration: const InputDecoration(labelText: 'Ad'),
              ),
              const SizedBox(height: 24),
              HStreamFocusCard(
                focusNode: button,
                onTap: () {},
                child: const Text('İleri'),
              ),
            ],
          ),
        ),
      ),
    );

    input.requestFocus();
    await tester.pump();
    expect(input.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(
      button.hasFocus,
      isTrue,
      reason: 'D-pad aşağı odaklanabilir düğmeye geçmeli',
    );
  });
}
