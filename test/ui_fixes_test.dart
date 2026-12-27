import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/core/database/app_database.dart';
import 'package:hstream/core/database/enums.dart';
import 'package:hstream/core/theme/hstream_theme.dart';
import 'package:hstream/core/widgets/hstream_common.dart';
import 'package:hstream/features/downloads/presentation/downloads_providers.dart';
import 'package:hstream/features/downloads/presentation/downloads_screen.dart';
import 'package:hstream/l10n/gen/app_localizations.dart';
import 'package:hstream/features/settings/presentation/settings_widgets.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

Download _download({
  required int mediaId,
  required DownloadStatus status,
  int downloadedBytes = 0,
  int totalBytes = 100,
}) {
  final now = DateTime(2026, 1, 1);
  return Download(
    id: mediaId,
    profileId: 1,
    mediaId: mediaId,
    status: status,
    downloadedBytes: downloadedBytes,
    totalBytes: totalBytes,
    createdAt: now,
    updatedAt: now,
  );
}

MediaItem _item(int id, String name) => MediaItem(
  id: id,
  sourceId: 1,
  kind: MediaKind.movie,
  stableKey: 'movie:$id',
  name: name,
  normalizedName: name.toLowerCase(),
  url: 'http://example.com/$id.mp4',
  sortOrder: id,
  isAdult: false,
  addedAt: DateTime(2026, 1, 1),
);

void main() {
  testWidgets('onay diyaloğu düğmeleri dar ekranda yan yana kalır', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: HStreamTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showHStreamConfirmDialog(
                  context,
                  title: 'İzleme geçmişini sil',
                  message: 'Tüm izleme geçmişi silinecek.',
                  confirmLabel: 'Geçmişi sil',
                  cancelLabel: 'Vazgeç',
                  destructive: true,
                ),
                child: const Text('Aç'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();

    final cancel = tester.getRect(
      find.widgetWithText(OutlinedButton, 'Vazgeç'),
    );
    final confirm = tester.getRect(
      find.widgetWithText(FilledButton, 'Geçmişi sil'),
    );
    expect(cancel.center.dy, closeTo(confirm.center.dy, 1));
    expect(confirm.left, greaterThan(cancel.right));
    expect(cancel.width, closeTo(confirm.width, 1));
  });

  testWidgets('indirilenler sayfası aktif yüzdeyi ve diğer grupları gösterir', (
    tester,
  ) async {
    final l = lookupAppLocalizations(const Locale('tr'));
    final items = <DownloadItem>[
      (
        download: _download(
          mediaId: 1,
          status: DownloadStatus.downloading,
          downloadedBytes: 45,
          totalBytes: 100,
        ),
        item: _item(1, 'Devam Eden Film'),
      ),
      (
        download: _download(
          mediaId: 2,
          status: DownloadStatus.completed,
          downloadedBytes: 100,
          totalBytes: 100,
        ),
        item: _item(2, 'Biten Film'),
      ),
      (
        download: _download(mediaId: 3, status: DownloadStatus.failed),
        item: _item(3, 'Başarısız Film'),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [downloadItemsProvider.overrideWith((ref) => items)],
        child: MaterialApp(
          theme: HStreamTheme.dark,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const DownloadsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(l.downloads), findsOneWidget);
    expect(find.text(l.activeDownloads), findsOneWidget);
    expect(find.text(l.downloading(45)), findsOneWidget);
    expect(find.text('Devam Eden Film'), findsOneWidget);
    expect(find.text(l.completedDownloads), findsOneWidget);
    expect(find.text(l.downloaded), findsOneWidget);
    expect(find.text(l.otherDownloads), findsOneWidget);
    expect(find.byIcon(Symbols.close_rounded), findsOneWidget);
    expect(find.byIcon(Symbols.refresh_rounded), findsOneWidget);
  });

  testWidgets('indirilenler sayfası boşken yönlendirici mesaj gösterir', (
    tester,
  ) async {
    final l = lookupAppLocalizations(const Locale('tr'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          downloadItemsProvider.overrideWith((ref) => const <DownloadItem>[]),
        ],
        child: MaterialApp(
          theme: HStreamTheme.dark,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const DownloadsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(l.downloadEmptyTitle), findsOneWidget);
    expect(find.text(l.downloadEmptyMessage), findsOneWidget);
  });

  testWidgets('uzun açıklama kısaltılır ve Devamını oku ile açılır', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HStreamTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 240,
              child: HStreamExpandableText(
                text: List.filled(30, 'Uzun açıklama satırı').join(' '),
                style: const TextStyle(fontSize: 14),
                readMoreLabel: 'Devamını oku',
                showLessLabel: 'Daha az',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Devamını oku'), findsOneWidget);
    await tester.tap(find.text('Devamını oku'));
    await tester.pump();
    expect(find.text('Daha az'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: HStreamTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 240,
              child: HStreamExpandableText(
                text: 'Kısa açıklama.',
                style: const TextStyle(fontSize: 14),
                readMoreLabel: 'Devamını oku',
                showLessLabel: 'Daha az',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Devamını oku'), findsNothing);
  });

  testWidgets('çoklu seçim satırı işaretli liste açar', (tester) async {
    var selected = <int>{1};
    await tester.pumpWidget(
      MaterialApp(
        theme: HStreamTheme.dark,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SettingsMultiMenuTile<int>(
              icon: Symbols.star_rounded,
              title: 'Kısayollar',
              valueLabel: '${selected.length} / 2 seçili',
              options: const [
                (
                  value: 1,
                  icon: Symbols.star_rounded,
                  label: 'Bir',
                  subtitle: null,
                ),
                (
                  value: 2,
                  icon: Symbols.star_rounded,
                  label: 'İki',
                  subtitle: null,
                ),
              ],
              selected: selected,
              onChanged: (value) => setState(() => selected = value),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Kısayollar'));
    await tester.pumpAndSettle();
    expect(find.text('Bir'), findsOneWidget);
    expect(find.text('İki'), findsOneWidget);
    await tester.tap(find.text('İki'));
    await tester.pump();
    expect(selected, {1, 2});
  });
}
