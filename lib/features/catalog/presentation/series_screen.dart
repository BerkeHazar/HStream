import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/enums.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'catalog_browser.dart';

/// Diziler bölümü: kategori çipleri ve poster ızgarası.
class SeriesScreen extends ConsumerWidget {
  const SeriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return CatalogBrowser(
      kind: MediaKind.series,
      title: l.navSeries,
      emptyIcon: Symbols.video_library_rounded,
      emptyTitle: l.noSeriesTitle,
      emptyMessage: l.noSeriesMessage,
    );
  }
}
