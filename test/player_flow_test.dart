import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/app.dart';
import 'package:hstream/app/providers.dart';
import 'package:hstream/core/database/app_database.dart';
import 'package:hstream/core/database/enums.dart';
import 'package:hstream/core/utils/search_text.dart';
import 'package:hstream/features/player/data/fake_player_engine.dart';
import 'package:hstream/features/player/presentation/player_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(AppDatabase, SharedPreferences)> _seed() async {
  SharedPreferences.setMockInitialValues({'hs.onboardingDone': true});
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase.memory();
  final profileId = await db.profileDao.create('Test');
  await prefs.setInt('hs.activeProfileId', profileId);
  final sourceId = await db.sourceDao.create(
    profileId: profileId,
    name: 'Kaynak',
    kind: SourceKind.m3uUrl,
    url: 'http://example.com/list.m3u',
  );
  await db.catalogDao.upsertCategory(
    sourceId: sourceId,
    kind: CategoryKind.series,
    name: 'Dram',
    normalizedName: normalizeSearchText('Dram'),
    isAdult: false,
    sortOrder: 0,
  );
  await db.catalogDao.upsertMediaBatch([
    MediaItemsCompanion.insert(
      sourceId: sourceId,
      kind: MediaKind.series,
      stableKey: 'series-1',
      name: 'Deneme Dizisi',
      normalizedName: normalizeSearchText('Deneme Dizisi'),
      streamRef: const Value('series-ref-1'),
      seriesRef: const Value('series-ref-1'),
      sortOrder: const Value(0),
    ),
    MediaItemsCompanion.insert(
      sourceId: sourceId,
      kind: MediaKind.episode,
      stableKey: 'episode-1',
      name: 'Pilot',
      normalizedName: normalizeSearchText('Pilot'),
      seriesRef: const Value('series-ref-1'),
      seasonNumber: const Value(1),
      episodeNumber: const Value(1),
      url: const Value('http://example.com/ep1.mp4'),
      sortOrder: const Value(0),
    ),
  ]);
  return (db, prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('dizi bölümüne dokununca oynatıcı açılır', (tester) async {
    final (db, prefs) = await _seed();

    tester.view.physicalSize = const Size(412 * 3, 892 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
          playerEngineFactoryProvider.overrideWithValue(
            () => FakePlayerEngine(),
          ),
        ],
        child: const HStreamApp(),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    await tester.tap(find.byKey(const ValueKey('nav_item_3')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.tap(find.text('Deneme Dizisi'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.text('Episodes'), findsOneWidget);
    expect(find.text('Pilot'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Pilot'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(find.byType(PlayerScreen), findsOneWidget);
    expect(find.text('Pilot'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
  });
}
