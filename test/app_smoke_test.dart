import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/app.dart';
import 'package:hstream/app/app_shell.dart';
import 'package:hstream/app/providers.dart';
import 'package:hstream/core/database/app_database.dart';
import 'package:hstream/features/onboarding/presentation/source_wizard_screen.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ilk açılışta kurulum sihirbazı gösterilir', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.memory();
    await db.profileDao.create('Profil 1');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const HStreamApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(SourceWizardScreen), findsOneWidget);
    expect(find.text('Welcome to HStream'), findsOneWidget);
    // Hiçbir kaynak türü baştan seçili görünmez.
    expect(find.byIcon(Symbols.check_circle_rounded), findsNothing);
  });

  testWidgets('kurulum tamamlanmışsa ana kabuk açılır', (tester) async {
    SharedPreferences.setMockInitialValues({
      'hs.onboardingDone': true,
      'hs.activeProfileId': 1,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.memory();
    await db.profileDao.create('Profil 1');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const HStreamApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('No sources yet'), findsOneWidget);

    // Drift akışlarının kapanış zamanlayıcısını gerçek asenkron alanda boşalt.
    await tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
  });
}
