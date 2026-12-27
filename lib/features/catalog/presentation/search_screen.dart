import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../core/widgets/hstream_text_field.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../player/presentation/playback_launcher.dart';
import 'widgets/catalog_widgets.dart';
import 'widgets/movie_details_sheet.dart';

/// Tüm içerikte FTS5 ile anlık arama. Sonuçlar tür ve kilitli kategorilere
/// göre süzülür; yazarken 250 ms beklenir.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final HStreamInputFocusNode _focusNode = HStreamInputFocusNode(
    debugLabel: 'search',
  );
  Timer? _debounce;
  int _requestId = 0;
  String _query = '';
  MediaKind? _filter;
  List<MediaItem> _results = const [];
  bool _searching = false;
  Object? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _query = value;
      _runSearch();
    });
    if (mounted) setState(() {});
  }

  void _setFilter(MediaKind? kind) {
    if (_filter == kind) return;
    setState(() => _filter = kind);
    _runSearch();
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {
      _query = '';
      _results = const [];
      _error = null;
      _searching = false;
    });
  }

  Future<void> _runSearch() async {
    final profileId = ref.read(activeProfileIdProvider);
    final text = _query.trim();
    if (profileId == null || text.isEmpty) {
      if (mounted) {
        setState(() {
          _results = const [];
          _searching = false;
          _error = null;
        });
      }
      return;
    }
    final requestId = ++_requestId;
    if (mounted) {
      setState(() {
        _searching = true;
        _error = null;
      });
    }
    try {
      final items = await ref
          .read(catalogRepositoryProvider)
          .searchMedia(
            profileId: profileId,
            query: text,
            kind: _filter,
            limit: 60,
            excludedCategoryIds: ref.read(hiddenCategoryIdsProvider),
            hideAdult: ref.read(parentalLockUnknownProvider),
          );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _results = items;
        _searching = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error;
        _searching = false;
      });
    }
  }

  void _open(MediaItem item) {
    switch (item.kind) {
      case MediaKind.live:
      case MediaKind.episode:
        unawaited(launchSingleItem(context, ref, item: item));
      case MediaKind.movie:
        unawaited(showMovieDetailsSheet(context, ref, item));
      case MediaKind.series:
        unawaited(context.push('/series/${item.id}'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final profileId = ref.watch(activeProfileIdProvider);
    // Profil değişince önceki profilin arama sonuçları gösterilmemeli.
    ref.listen<int?>(activeProfileIdProvider, (previous, next) {
      if (previous == next) return;
      setState(() => _results = const []);
      if (_query.trim().isNotEmpty) unawaited(_runSearch());
    });
    final hidden = ref.watch(hiddenCategoryIdsProvider);
    final lockUnknown = ref.watch(parentalLockUnknownProvider);

    // Kaynak / favori değişikliklerinde açık aramayı tazele.
    ref.listen<AsyncValue<void>>(catalogChangesProvider, (_, _) {
      if (_query.trim().isNotEmpty) unawaited(_runSearch());
    });

    final visible = _query.trim().isEmpty
        ? const <MediaItem>[]
        : [
            for (final item in _results)
              if (item.categoryId == null || !hidden.contains(item.categoryId))
                if (!(lockUnknown && item.isAdult)) item,
          ];
    final liveItems = visible
        .where((item) => item.kind == MediaKind.live)
        .toList();

    return ColoredBox(
      color: c.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(title: l.navSearch),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                onChanged: _onChanged,
                onSubmitted: (_) {
                  _debounce?.cancel();
                  _query = _controller.text;
                  unawaited(_runSearch());
                },
                textInputAction: TextInputAction.search,
                style: Theme.of(context).textTheme.bodyLarge,
                decoration: InputDecoration(
                  hintText: l.searchHint,
                  prefixIcon: Icon(Symbols.search_rounded, color: c.muted),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l.close,
                          icon: Icon(
                            Symbols.close_rounded,
                            color: c.muted,
                            size: 20,
                          ),
                          onPressed: _clear,
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  HStreamChip(
                    label: l.filterAll,
                    icon: Symbols.apps_rounded,
                    selected: _filter == null,
                    onTap: () => _setFilter(null),
                  ),
                  const SizedBox(width: 8),
                  HStreamChip(
                    label: l.filterLive,
                    icon: Symbols.live_tv_rounded,
                    selected: _filter == MediaKind.live,
                    onTap: () => _setFilter(MediaKind.live),
                  ),
                  const SizedBox(width: 8),
                  HStreamChip(
                    label: l.filterMovies,
                    icon: Symbols.movie_rounded,
                    selected: _filter == MediaKind.movie,
                    onTap: () => _setFilter(MediaKind.movie),
                  ),
                  const SizedBox(width: 8),
                  HStreamChip(
                    label: l.filterSeries,
                    icon: Symbols.video_library_rounded,
                    selected: _filter == MediaKind.series,
                    onTap: () => _setFilter(MediaKind.series),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: _buildBody(context, l, profileId, visible, liveItems),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l,
    int? profileId,
    List<MediaItem> visible,
    List<MediaItem> liveItems,
  ) {
    if (_query.trim().isEmpty) {
      return HStreamEmptyState(
        icon: Symbols.search_rounded,
        title: l.searchPromptTitle,
        message: l.searchPromptMessage,
      );
    }
    if (_searching && visible.isEmpty) {
      return const Center(child: HStreamLoadingView());
    }
    if (_error != null && visible.isEmpty) {
      return HStreamErrorView(
        title: l.errorGeneric,
        message: l.errorNetwork,
        onRetry: () => unawaited(_runSearch()),
        retryLabel: l.retry,
      );
    }
    if (visible.isEmpty) {
      return HStreamEmptyState(
        icon: Symbols.search_off_rounded,
        title: l.searchEmptyTitle,
        message: l.searchEmptyMessage,
      );
    }
    final favorites = profileId == null
        ? const <int>{}
        : ref.watch(favoriteIdsStreamProvider(profileId)).value ??
              const <int>{};
    final repository = ref.read(catalogRepositoryProvider);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: visible.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final item = visible[index];
        final Widget child;
        if (item.kind == MediaKind.live) {
          final liveIndex = liveItems.indexOf(item);
          child = HStreamChannelTile(
            item: item,
            isFavorite: favorites.contains(item.id),
            onTap: () => unawaited(
              launchPlayer(context, ref, items: liveItems, index: liveIndex),
            ),
            onToggleFavorite: profileId == null
                ? null
                : () =>
                      unawaited(repository.toggleFavorite(profileId, item.id)),
          );
        } else {
          child = _SearchMediaTile(
            item: item,
            isFavorite: favorites.contains(item.id),
            onTap: () => _open(item),
            onToggleFavorite: profileId == null
                ? null
                : () =>
                      unawaited(repository.toggleFavorite(profileId, item.id)),
          );
        }
        return RepaintBoundary(child: child);
      },
    );
  }
}

/// Film / dizi arama sonucu satırı.
class _SearchMediaTile extends StatelessWidget {
  const _SearchMediaTile({
    required this.item,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final MediaItem item;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback? onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    final typeLabel = switch (item.kind) {
      MediaKind.movie => l.typeMovie,
      MediaKind.series => l.typeSeries,
      MediaKind.episode => l.typeEpisode,
      MediaKind.live => l.typeLive,
    };
    return Row(
      children: [
        Expanded(
          child: HStreamFocusCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            borderRadius: HStreamTokens.radiusCard,
            backgroundColor: c.surface,
            semanticLabel: item.name,
            child: Row(
              children: [
                HStreamNetworkImage(
                  url: item.logo,
                  width: 46,
                  height: 66,
                  fit: BoxFit.cover,
                  cacheWidth: 160,
                  borderRadius: BorderRadius.circular(6),
                  fallbackIcon: item.kind == MediaKind.series
                      ? Symbols.video_library_rounded
                      : Symbols.movie_rounded,
                  fallbackIconSize: 18,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          HStreamTag(typeLabel),
                          if (item.year != null) HStreamTag('${item.year}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onToggleFavorite != null)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: HStreamIconButton(
              icon: Symbols.favorite_rounded,
              iconFill: isFavorite ? 1 : 0,
              color: isFavorite ? c.accent : c.muted,
              tooltip: isFavorite ? l.removeFavorite : l.addFavorite,
              onPressed: onToggleFavorite,
              iconSize: 26,
              size: 48,
            ),
          ),
      ],
    );
  }
}
