import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/app.dart';
import 'package:hstream/app/providers.dart';
import 'package:hstream/core/database/app_database.dart';
import 'package:hstream/core/database/enums.dart';
import 'package:hstream/core/utils/search_text.dart';
import 'package:hstream/core/widgets/hstream_logo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(AppDatabase, SharedPreferences, int)> _seed() async {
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
  final movieCat = await db.catalogDao.upsertCategory(
    sourceId: sourceId,
    kind: CategoryKind.movie,
    name: 'Aksiyon',
    normalizedName: normalizeSearchText('Aksiyon'),
    isAdult: false,
    sortOrder: 0,
  );
  final seriesCat = await db.catalogDao.upsertCategory(
    sourceId: sourceId,
    kind: CategoryKind.series,
    name: 'Dram',
    normalizedName: normalizeSearchText('Dram'),
    isAdult: false,
    sortOrder: 1,
  );
  await db.catalogDao.upsertMediaBatch([
    MediaItemsCompanion.insert(
      sourceId: sourceId,
      categoryId: Value(movieCat),
      kind: MediaKind.movie,
      stableKey: 'movie-1',
      name: 'Deneme Filmi',
      normalizedName: normalizeSearchText('Deneme Filmi'),
      url: const Value('http://example.com/m1.mp4'),
      sortOrder: const Value(0),
    ),
    MediaItemsCompanion.insert(
      sourceId: sourceId,
      categoryId: Value(seriesCat),
      kind: MediaKind.series,
      stableKey: 'series-1',
      name: 'Deneme Dizisi',
      normalizedName: normalizeSearchText('Deneme Dizisi'),
      streamRef: const Value('series-ref-1'),
      seriesRef: const Value('series-ref-1'),
      sortOrder: const Value(0),
    ),
  ]);
  return (db, prefs, profileId);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('telefon: ana sayfa film/dizi rafları ve sekmeler çalışır', (
    tester,
  ) async {
    final (db, prefs, profileId) = await _seed();
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;

    tester.view.physicalSize = const Size(412 * 3, 892 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const HStreamApp(),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    // Ana sayfada hem film hem dizi rafı görünür; alt çubukta logo yoktur,
    // başlıkta tek logo bulunur.
    expect(find.text('Deneme Filmi'), findsWidgets);
    expect(find.text('Deneme Dizisi'), findsWidgets);
    expect(find.byType(HStreamLogo), findsOneWidget);

    // Filmler sekmesi. Basılı tutulurken alt bar öğesinin yüksekliği
    // değişmemeli (çubuk titrememesi).
    final navMovies = find.byKey(const ValueKey('nav_item_2'));
    final navHeight = tester.getSize(navMovies).height;
    final gesture = await tester.startGesture(tester.getCenter(navMovies));
    await tester.pump();
    expect(tester.getSize(navMovies).height, closeTo(navHeight, 0.01));
    await gesture.up();
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.text('Deneme Filmi'), findsOneWidget);
    expect(find.text('Something went wrong.'), findsNothing);

    // Filme dokun: ayrıntı sayfası açılır.
    await tester.tap(find.text('Deneme Filmi'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.text('Play'), findsOneWidget);

    // Alt sayfayı kapat.
    await tester.tapAt(const Offset(8, 8));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    // Diziler sekmesi.
    await tester.tap(find.byKey(const ValueKey('nav_item_3')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.text('Deneme Dizisi'), findsOneWidget);
    expect(find.text('Something went wrong.'), findsNothing);

    // Diziye dokun: ayrıntı ekranı açılır.
    await tester.tap(find.text('Deneme Dizisi'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.text('Episodes'), findsOneWidget);

    for (final e in errors) {
      // ignore: avoid_print
      print('ERROR: ${e.exceptionAsString()}');
    }
    expect(errors, isEmpty);

    await tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    FlutterError.onError = previous;
    expect(profileId, 1);
  });

  testWidgets('tablet: tek sütunlu ana sayfa ve tek logo taşmaz', (
    tester,
  ) async {
    final (db, prefs, profileId) = await _seed();

    // Sağ sütuna düşecek bir favori kanal ekle; tek sütunda aşağıda kalmalı.
    final sourceId = (await db.select(db.sources).getSingle()).id;
    final liveId = await db
        .into(db.mediaItems)
        .insert(
          MediaItemsCompanion.insert(
            sourceId: sourceId,
            kind: MediaKind.live,
            stableKey: 'live-fav-1',
            name: 'Favori Kanal',
            normalizedName: normalizeSearchText('Favori Kanal'),
            url: const Value('http://example.com/live1.m3u8'),
          ),
        );
    await db
        .into(db.favoriteItems)
        .insert(
          FavoriteItemsCompanion.insert(
            profileId: profileId,
            mediaId: liveId,
          ),
        );

    tester.view.physicalSize = const Size(1280 * 2, 800 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const HStreamApp(),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(find.byKey(const ValueKey('rail_item_0')), findsOneWidget);
    expect(find.text('Deneme Filmi'), findsWidgets);
    expect(find.text('Deneme Dizisi'), findsWidgets);
    // Logo yalnızca yan menüde bir kez görünür; ana sayfa başlığında yoktur.
    expect(find.byType(HStreamLogo), findsOneWidget);

    // Tek sütun: favori kanal bölümü film rafının altında, sağında değil.
    final moviePos = tester.getTopLeft(find.text('Deneme Filmi').first);
    final favoritePos = tester.getTopLeft(find.text('Favori Kanal').first);
    expect(favoritePos.dy, greaterThan(moviePos.dy + 200));
    expect((favoritePos.dx - moviePos.dx).abs(), lessThan(80));

    await tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
  });

  testWidgets('tablet dikey: dar yan çubukta öğeler sıkışık değil', (
    tester,
  ) async {
    final (db, prefs, _) = await _seed();
    tester.view.physicalSize = const Size(800 * 2, 1280 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const HStreamApp(),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    // Tasarım ve çubuk genişliği aynı kalır; öğeler eşit boşlukla dizilir.
    final first = tester.getRect(find.byKey(const ValueKey('rail_item_0')));
    final second = tester.getRect(find.byKey(const ValueKey('rail_item_1')));
    final last = tester.getRect(find.byKey(const ValueKey('rail_item_6')));
    expect(first.left, greaterThanOrEqualTo(0));
    expect(last.right, lessThanOrEqualTo(92));
    expect(second.top - first.bottom, greaterThanOrEqualTo(10));
    // Üst ve alt boşluklar birbirine yakın (eşit dağılım).
    final topGap = first.top;
    final bottomGap = 1280 - last.bottom;
    expect((topGap - bottomGap).abs(), lessThan(90));

    await tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
  });
}
