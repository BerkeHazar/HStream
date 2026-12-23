import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_preferences.dart';
import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../settings/presentation/pin_prompt_dialog.dart';
import 'catalog_providers.dart';
import 'widgets/catalog_widgets.dart';
import 'widgets/movie_details_sheet.dart';

/// Film ve dizi tarayıcısı: kategori çipleri, favoriler ve sayfalanan ızgara.
class CatalogBrowser extends ConsumerStatefulWidget {
  const CatalogBrowser({
    super.key,
    required this.kind,
    required this.title,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  /// Yalnızca [MediaKind.movie] veya [MediaKind.series].
  final MediaKind kind;
  final String title;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;

  @override
  ConsumerState<CatalogBrowser> createState() => _CatalogBrowserState();
}

class _CatalogBrowserState extends ConsumerState<CatalogBrowser> {
  int? _selectedCategoryId;
  bool _showFavorites = false;

  CategoryKind get _categoryKind => widget.kind == MediaKind.movie
      ? CategoryKind.movie
      : CategoryKind.series;

  Future<void> _onLockedTap(int categoryId) async {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final l = AppLocalizations.of(context);
    final prefs = ref.read(appPreferencesProvider);
    if (prefs.hasPin(profileId)) {
      final ok = await showPinPromptDialog(
        context,
        profileId: profileId,
        title: l.parentalEnterPin,
        subtitle: l.unlockCategory,
      );
      if (!ok || !mounted) return;
    }
    ref.read(parentalUnlockedProvider.notifier).unlock(categoryId);
    setState(() {
      _showFavorites = false;
      _selectedCategoryId = categoryId;
    });
  }

  void _openItem(MediaItem item) {
    if (item.kind == MediaKind.series) {
      unawaited(context.push('/series/${item.id}'));
    } else {
      unawaited(showMovieDetailsSheet(context, ref, item));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final profileId = ref.watch(activeProfileIdProvider);
    if (profileId == null) {
      return const ColoredBox(
        color: Colors.transparent,
        child: Center(child: HStreamLoadingView()),
      );
    }
    // Profil değişince seçili kategori eski profile ait olabilir; sıfırla.
    ref.listen<int?>(activeProfileIdProvider, (previous, next) {
      if (previous != next && mounted && _selectedCategoryId != null) {
        setState(() => _selectedCategoryId = null);
      }
    });

    final categories =
        ref
            .watch(
              allCategoriesStreamProvider((
                profileId: profileId,
                kind: _categoryKind,
              )),
            )
            .value ??
        const <Category>[];
    final hidden = {
      ...ref.watch(hiddenCategoryIdsProvider),
      // Kilit listesi henüz bilinmiyorsa yetişkin kategoriler temkinli gizlenir.
      if (ref.watch(parentalLockUnknownProvider))
        for (final category in categories)
          if (category.isAdult) category.id,
    };
    final settings = ref.watch(settingsControllerProvider);
    final layout = widget.kind == MediaKind.movie
        ? settings.movieLayout
        : settings.seriesLayout;
    final counts = ref.watch(catalogCountsProvider(profileId)).value;
    final String? subtitle = counts == null
        ? null
        : widget.kind == MediaKind.movie
        ? l.moviesCount(counts.movie)
        : l.seriesCount(counts.series);

    return ColoredBox(
      color: c.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: widget.title,
              subtitle: subtitle,
              actions: [
                HStreamIconButton(
                  icon: layout == AppLayout.list
                      ? Icons.grid_view_outlined
                      : Icons.view_list_outlined,
                  tooltip: layout == AppLayout.list ? l.gridView : l.listView,
                  onPressed: () {
                    final next = layout == AppLayout.list
                        ? AppLayout.grid
                        : AppLayout.list;
                    final controller = ref.read(
                      settingsControllerProvider.notifier,
                    );
                    unawaited(
                      widget.kind == MediaKind.movie
                          ? controller.setMovieLayout(next)
                          : controller.setSeriesLayout(next),
                    );
                  },
                ),
                const SizedBox(width: 4),
                HStreamIconButton(
                  icon: Icons.search,
                  tooltip: l.search,
                  onPressed: () => context.go('/search'),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
              // Mod çipleri dar ekranlarda taşmaz; yatay kaydırılabilir.
              child: SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  children: [
                    HStreamChip(
                      label: l.favorites,
                      icon: Icons.favorite_border,
                      selected: _showFavorites,
                      onTap: () => setState(() => _showFavorites = true),
                    ),
                    const SizedBox(width: 8),
                    HStreamChip(
                      label: l.allCategories,
                      icon: Icons.grid_view_outlined,
                      selected: !_showFavorites,
                      onTap: () => setState(() => _showFavorites = false),
                    ),
                  ],
                ),
              ),
            ),
            if (!_showFavorites) ...[
              HStreamCategoryChips(
                categories: categories,
                selectedCategoryId: _selectedCategoryId,
                allLabel: l.allCategories,
                hiddenCategoryIds: hidden,
                onSelected: (id) => setState(() => _selectedCategoryId = id),
                onLockedTap: (id) => unawaited(_onLockedTap(id)),
              ),
              const SizedBox(height: 4),
            ],
            Expanded(
              child: _showFavorites
                  ? _FavoritesGrid(kind: widget.kind, onOpen: _openItem)
                  : PagedMediaView(
                      kind: widget.kind,
                      categoryId: _selectedCategoryId,
                      layout: layout == AppLayout.list
                          ? PagedLayout.list
                          : PagedLayout.grid,
                      emptyIcon: widget.emptyIcon,
                      emptyTitle: widget.emptyTitle,
                      emptyMessage: widget.emptyMessage,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Seçili türdeki favorilerin poster ızgarası.
class _FavoritesGrid extends ConsumerWidget {
  const _FavoritesGrid({required this.kind, required this.onOpen});

  final MediaKind kind;
  final ValueChanged<MediaItem> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profileId = ref.watch(activeProfileIdProvider);
    final hidden = ref.watch(hiddenCategoryIdsProvider);
    final future = ref.watch(mediaFavoritesProvider(kind));
    if (profileId == null) {
      return const Center(child: HStreamLoadingView());
    }
    return future.when(
      loading: () => const Center(child: HStreamLoadingView()),
      error: (_, _) => HStreamEmptyState(
        icon: Icons.error_outline,
        title: l.errorGeneric,
        message: l.errorNetwork,
      ),
      data: (all) {
        final items = [
          for (final item in all)
            if (item.categoryId == null || !hidden.contains(item.categoryId))
              item,
        ];
        if (items.isEmpty) {
          return HStreamEmptyState(
            icon: Icons.favorite_border,
            title: l.noFavoritesTitle,
            message: l.noFavoritesMessage,
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 180,
            mainAxisExtent: 296,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return RepaintBoundary(
              child: HStreamPosterCard(
                item: item,
                onTap: () => onOpen(item),
              ),
            );
          },
        );
      },
    );
  }
}
