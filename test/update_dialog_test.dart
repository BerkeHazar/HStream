import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/app.dart';
import 'package:hstream/app/providers.dart';
import 'package:hstream/core/database/app_database.dart';
import 'package:hstream/features/updater/data/update_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('açılışta güncelleme varsa pencere çıkar ve Daha sonra kapatır', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'hs.onboardingDone': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.memory();
    final profileId = await db.profileDao.create('Test');
    await prefs.setInt('hs.activeProfileId', profileId);

    const info = UpdateInfo(
      version: '9.9.9',
      tagName: 'v9.9.9',
      notes: 'Yeni özellikler',
      apkUrl: 'https://example.com/HStream.apk',
      apkSizeBytes: 123,
      htmlUrl: 'https://example.com/release',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
          launchUpdateCheckProvider.overrideWithValue(() async => info),
        ],
        child: const HStreamApp(),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(find.text('Software update'), findsOneWidget);
    expect(find.text('Version 9.9.9 is available'), findsOneWidget);
    expect(find.text('Yeni özellikler'), findsOneWidget);
    expect(find.text('Download update'), findsOneWidget);

    await tester.tap(find.text('Later'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.text('Yeni özellikler'), findsNothing);

    await tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
  });
}
