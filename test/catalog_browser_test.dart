import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/providers.dart';
import 'package:hstream/core/database/app_database.dart';
import 'package:hstream/core/database/enums.dart';
import 'package:hstream/core/theme/hstream_theme.dart';
import 'package:hstream/core/utils/search_text.dart';
import 'package:hstream/features/catalog/presentation/catalog_browser.dart';
import 'package:hstream/l10n/gen/app_localizations.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('film tarayıcısı hata vermeden açılır', (tester) async {
    SharedPreferences.setMockInitialValues({
      'hs.onboardingDone': true,
      'hs.activeProfileId': 1,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.memory();
    final profileId = await db.profileDao.create('Test');
    final sourceId = await db.sourceDao.create(
      profileId: profileId,
      name: 'Kaynak',
      kind: SourceKind.m3uUrl,
      url: 'http://example.com/list.m3u',
    );
    final categoryId = await db.catalogDao.upsertCategory(
      sourceId: sourceId,
      kind: CategoryKind.movie,
      name: 'Aksiyon',
      normalizedName: normalizeSearchText('Aksiyon'),
      isAdult: false,
      sortOrder: 0,
    );
    await db.catalogDao.upsertMediaBatch([
      MediaItemsCompanion.insert(
        sourceId: sourceId,
        categoryId: Value(categoryId),
        kind: MediaKind.movie,
        stableKey: 'm1',
        name: 'Deneme Filmi',
        normalizedName: normalizeSearchText('Deneme Filmi'),
        url: const Value('http://example.com/m1.mp4'),
        sortOrder: const Value(0),
      ),
    ]);
    await prefs.setInt('hs.activeProfileId', profileId);
    addTearDown(prefs.clear);

    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    await tester.binding.setSurfaceSize(const Size(412, 892));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: HStreamTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('tr'),
          home: const Scaffold(
            body: CatalogBrowser(
              kind: MediaKind.movie,
              title: 'Filmler',
              emptyIcon: Symbols.movie_rounded,
              emptyTitle: 'Film yok',
              emptyMessage: 'Boş',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    final texts = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data)
        .toList();
    // ignore: avoid_print
    print('TEXTS: $texts');
    for (final e in errors) {
      // ignore: avoid_print
      print('ERROR: ${e.exceptionAsString()}');
    }
    expect(errors, isEmpty);

    // Drift akışlarının kapanış zamanlayıcısını gerçek asenkron alanda boşalt.
    await tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
  });
}
