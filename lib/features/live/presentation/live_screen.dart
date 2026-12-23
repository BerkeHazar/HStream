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
import '../../catalog/presentation/catalog_providers.dart';
import '../../catalog/presentation/widgets/catalog_widgets.dart';
import '../../player/presentation/playback_launcher.dart';
import '../../settings/presentation/pin_prompt_dialog.dart';

/// Canlı TV görünümü: kategori, favori ve son izlenenler sekmeleri.
///
/// Liste anahtar tabanlı sayfalama ile yüklenir; bir kanala dokununca yüklü
/// kanallar oynatma kuyruğu olarak oynatıcıya geçirilir (hızlı zapping).
enum _LiveMode { all, favorites, recent }

/// Canlı favori kanalları (profil başına).
final liveFavoritesProvider =
    FutureProvider.autoDispose<List<MediaItem>>((ref) async {
      final profileId = ref.watch(activeProfileIdProvider);
      ref.watch(catalogChangesProvider);
      if (profileId == null) return const [];
      return ref
          .watch(catalogRepositoryProvider)
          .getFavorites(
            profileId: profileId,
            kind: MediaKind.live,
            excludedCategoryIds: ref.watch(hiddenCategoryIdsProvider),
            hideAdult: ref.watch(parentalLockUnknownProvider),
          );
    });

class LiveScreen extends ConsumerStatefulWidget {
  const LiveScreen({super.key});

  @override
  ConsumerState<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends ConsumerState<LiveScreen> {
  _LiveMode _mode = _LiveMode.all;
  int? _selectedCategoryId;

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
      _mode = _LiveMode.all;
      _selectedCategoryId = categoryId;
    });
  }

  Future<void> _removeRecent(MediaItem item) async {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final l = AppLocalizations.of(context);
    final ok = await showHStreamConfirmDialog(
      context,
      title: l.removeRecentTitle,
      message: l.removeRecentMessage,
      confirmLabel: l.removeRecent,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref
        .read(catalogRepositoryProvider)
        .deleteHistoryEntry(profileId, item.id);
    if (mounted) showHStreamSnack(context, l.removedFromRecents);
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
      if (previous != next && mounted) {
        setState(() => _selectedCategoryId = null);
      }
    });

    final categories =
        ref
            .watch(
              allCategoriesStreamProvider((
                profileId: profileId,
                kind: CategoryKind.live,
              )),
            )
            .value ??
        const <Category>[];
    final lockUnknown = ref.watch(parentalLockUnknownProvider);
    final hidden = {
      ...ref.watch(hiddenCategoryIdsProvider),
      // Kilit listesi henüz bilinmiyorsa yetişkin kategoriler temkinli gizlenir.
      if (lockUnknown)
        for (final category in categories)
          if (category.isAdult) category.id,
    };
    final layout = ref.watch(settingsControllerProvider).liveLayout;
    final count = ref.watch(catalogCountsProvider(profileId)).value?.live;

    bool visible(MediaItem item) =>
        (item.categoryId == null || !hidden.contains(item.categoryId)) &&
        !(lockUnknown && item.isAdult);

    final Widget body;
    switch (_mode) {
      case _LiveMode.all:
        body = PagedMediaView(
          kind: MediaKind.live,
          categoryId: _selectedCategoryId,
          layout: layout == AppLayout.grid
              ? PagedLayout.grid
              : PagedLayout.list,
          emptyIcon: Icons.live_tv_outlined,
          emptyTitle: l.noChannelsTitle,
          emptyMessage: l.noChannelsMessage,
          scrollPadding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        );
      case _LiveMode.favorites:
        final favorites =
            (ref.watch(liveFavoritesProvider).value ?? const <MediaItem>[])
                .where(visible)
                .toList();
        body = _LiveList(
          items: favorites,
          emptyIcon: Icons.favorite_border,
          emptyTitle: l.noFavoritesTitle,
          emptyMessage: l.noFavoritesMessage,
        );
      case _LiveMode.recent:
        final recent =
            (ref.watch(recentChannelsProvider).value ?? const <MediaItem>[])
                .where(visible)
                .toList();
        body = _LiveList(
          items: recent,
          emptyIcon: Icons.history,
          emptyTitle: l.noRecentsTitle,
          emptyMessage: l.noRecentsMessage,
          onRemove: (item) => unawaited(_removeRecent(item)),
        );
    }

    return ColoredBox(
      color: c.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: l.navLive,
              subtitle: count != null ? l.channelsCount(count) : null,
              actions: [
                HStreamIconButton(
                  icon: layout == AppLayout.grid
                      ? Icons.view_list_outlined
                      : Icons.grid_view_outlined,
                  tooltip: layout == AppLayout.grid ? l.listView : l.gridView,
                  onPressed: () => unawaited(
                    ref
                        .read(settingsControllerProvider.notifier)
                        .setLiveLayout(
                          layout == AppLayout.grid
                              ? AppLayout.list
                              : AppLayout.grid,
                        ),
                  ),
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
                      label: l.all,
                      icon: Icons.apps,
                      selected: _mode == _LiveMode.all,
                      onTap: () => setState(() => _mode = _LiveMode.all),
                    ),
                    const SizedBox(width: 8),
                    HStreamChip(
                      label: l.favorites,
                      icon: Icons.favorite_border,
                      selected: _mode == _LiveMode.favorites,
                      onTap: () => setState(() => _mode = _LiveMode.favorites),
                    ),
                    const SizedBox(width: 8),
                    HStreamChip(
                      label: l.recent,
                      icon: Icons.history,
                      selected: _mode == _LiveMode.recent,
                      onTap: () => setState(() => _mode = _LiveMode.recent),
                    ),
                  ],
                ),
              ),
            ),
            if (_mode == _LiveMode.all) ...[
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
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// Basit kanal listesi (favoriler / son izlenenler). Yüklü liste zapping
/// kuyruğu olarak kullanılır.
class _LiveList extends ConsumerWidget {
  const _LiveList({
    required this.items,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
    this.onRemove,
  });

  final List<MediaItem> items;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;
  final ValueChanged<MediaItem>? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return HStreamEmptyState(
        icon: emptyIcon,
        title: emptyTitle,
        message: emptyMessage,
      );
    }
    final profileId = ref.watch(activeProfileIdProvider);
    final favorites = profileId == null
        ? const <int>{}
        : ref.watch(favoriteIdsStreamProvider(profileId)).value ??
              const <int>{};
    final repository = ref.read(catalogRepositoryProvider);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final item = items[index];
        return RepaintBoundary(
          child: HStreamChannelTile(
            item: item,
            isFavorite: favorites.contains(item.id),
            onTap: () => unawaited(
              launchPlayer(context, ref, items: items, index: index),
            ),
            onLongPress: onRemove == null ? null : () => onRemove!(item),
            onToggleFavorite: profileId == null
                ? null
                : () => unawaited(
                    repository.toggleFavorite(profileId, item.id),
                  ),
          ),
        );
      },
    );
  }
}
