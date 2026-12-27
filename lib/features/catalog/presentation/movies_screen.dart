import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/enums.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'catalog_browser.dart';

/// Filmler bölümü: kategori çipleri ve poster ızgarası.
class MoviesScreen extends ConsumerWidget {
  const MoviesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return CatalogBrowser(
      kind: MediaKind.movie,
      title: l.navMovies,
      emptyIcon: Symbols.movie_rounded,
      emptyTitle: l.noMoviesTitle,
      emptyMessage: l.noMoviesMessage,
    );
  }
}
