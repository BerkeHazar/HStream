import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/catalog_dao.dart';
import '../../../../core/database/enums.dart';
import '../../../../core/motion/hstream_motion.dart';
import '../../../../core/theme/hstream_colors.dart';
import '../../../../core/utils/search_text.dart';
import '../../../../core/widgets/hstream_common.dart';
import '../../../../core/widgets/hstream_focus_card.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../player/presentation/playback_launcher.dart';
import 'movie_details_sheet.dart';

// -----------------------------------------------------------------------------
// Poster kartı (film / dizi)
// -----------------------------------------------------------------------------

/// 2:3 poster oranlı film / dizi kartı. Odakta 3 px yukarı kayar.
class HStreamPosterCard extends StatelessWidget {
  const HStreamPosterCard({
    super.key,
    required this.item,
    required this.onTap,
    this.onLongPress,
    this.progress,
    this.footerLabel,
  });

  final MediaItem item;
  final VoidCallback onTap;

  /// Uzun basma (örn. son izlenenlerden kaldırma).
  final VoidCallback? onLongPress;

  /// 0..1 arası izleme ilerlemesi (devam eden içerikler için).
  final double? progress;

  /// Posterin altında gösterilen kısa etiket (örn. kalınan dakika).
  final String? footerLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final ratio = (progress ?? 0).clamp(0.0, 1.0);
    return HStreamFocusCard(
      onTap: onTap,
      onLongPress: onLongPress,
      padding: EdgeInsets.zero,
      borderRadius: HStreamTokens.radiusCard,
      backgroundColor: c.surface,
      focusedBackgroundColor: c.surfaceHigh,
      normalBorderColor: c.border,
      semanticLabel: item.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                HStreamNetworkImage(
                  url: item.logo,
                  fit: BoxFit.cover,
                  cacheWidth: 320,
                  fallbackIcon: item.kind == MediaKind.series
                      ? Symbols.video_library_rounded
                      : Symbols.movie_rounded,
                  fallbackIconSize: 30,
                ),
                if (item.kind == MediaKind.series)
                  Positioned(
                    left: 8,
                    top: 8,
                    child: HStreamTag(
                      toLocaleUpperCase(
                        AppLocalizations.of(context).typeSeries,
                      ),
                    ),
                  )
                else if (item.year != null)
                  Positioned(
                    left: 8,
                    top: 8,
                    child: HStreamTag('${item.year}'),
                  ),
                if (footerLabel != null && footerLabel!.isNotEmpty)
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: (progress != null && ratio > 0) ? 16 : 8,
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: HStreamTag(
                        footerLabel!,
                        icon: Symbols.play_arrow_rounded,
                      ),
                    ),
                  ),
                if (progress != null && ratio > 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: SizedBox(
                          height: 3,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColoredBox(color: c.text.withValues(alpha: 0.22)),
                              FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: ratio,
                                child: ColoredBox(color: c.accent),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Başlık alanı sabit yüksekliktedir; kart genişliği değişse de
          // uzun film / dizi adları iki satırda düzgün sığar.
          SizedBox(
            height: 58,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      color: c.text,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Kanal satırı
// -----------------------------------------------------------------------------

/// Canlı kanal satırı: logo, kanal numarası, ad ve favori düğmesi.
class HStreamChannelTile extends StatelessWidget {
  const HStreamChannelTile({
    super.key,
    required this.item,
    required this.onTap,
    this.onLongPress,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.trailing,
  });

  final MediaItem item;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;

  /// Sağdaki favori düğmesinin yerine geçen isteğe bağlı içerik.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: HStreamFocusCard(
            onTap: onTap,
            onLongPress: onLongPress,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            borderRadius: HStreamTokens.radiusCard,
            backgroundColor: c.surface,
            focusedBackgroundColor: c.surfaceHigh,
            normalBorderColor: c.border,
            semanticLabel: item.name,
            child: Row(
              children: [
                HStreamNetworkImage(
                  url: item.logo,
                  width: 52,
                  height: 38,
                  fit: BoxFit.contain,
                  cacheWidth: 160,
                  borderRadius: BorderRadius.circular(6),
                  fallbackIcon: Symbols.live_tv_rounded,
                  fallbackIconSize: 18,
                ),
                const SizedBox(width: 12),
                if (item.channelNumber != null) ...[
                  SizedBox(
                    width: 38,
                    child: HStreamMonoText(
                      '${item.channelNumber}',
                      fontSize: 12,
                      color: c.muted,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyLarge?.copyWith(
                          color: c.text,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (item.groupTitle != null &&
                          item.groupTitle!.trim().isNotEmpty)
                        Text(
                          item.groupTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: c.muted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (trailing != null)
          Padding(padding: const EdgeInsets.only(left: 4), child: trailing)
        else if (onToggleFavorite != null)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: HStreamIconButton(
              icon: Symbols.favorite_rounded,
              iconFill: isFavorite ? 1 : 0,
              color: isFavorite ? c.accent : c.muted,
              tooltip: isFavorite ? l.removeFavorite : l.addFavorite,
              onPressed: onToggleFavorite,
              iconSize: 22,
              size: 44,
            ),
          ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Kategori çipleri
// -----------------------------------------------------------------------------

/// Yatay kaydırılabilir seçilebilir çip.
class HStreamChip extends StatelessWidget {
  const HStreamChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.dimmed = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final fg = selected ? c.onAccent : (dimmed ? c.muted : c.text);
    return HStreamFocusCard(
      onTap: onTap,
      selected: selected,
      liftOnFocus: false,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      borderRadius: HStreamTokens.radiusButton,
      backgroundColor: selected ? c.accent : c.surface,
      focusedBackgroundColor: selected
          ? Color.alphaBlend(c.text.withValues(alpha: 0.14), c.accent)
          : c.surfaceHigh,
      normalBorderColor: selected ? c.accent : c.border,
      focusedBorderColor: selected ? c.text : c.accent,
      semanticLabel: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: fg, fill: selected ? 1 : 0),
            const SizedBox(width: 6),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: fg,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tek seçenekli kategori seçici: kategoriler yan yana dizilmez. Satır seçili
/// kategoriyi gösterir; dokununca açılan listeden tek kategori seçilir.
/// Kilitli kategoriler kilit simgesiyle gösterilir ve [onLockedTap] çağrılır.
class HStreamCategoryChips extends StatelessWidget {
  const HStreamCategoryChips({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.allLabel,
    required this.hiddenCategoryIds,
    required this.onSelected,
    this.onLockedTap,
    this.leading = const [],
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 4),
  });

  final List<Category> categories;
  final int? selectedCategoryId;
  final String allLabel;

  /// Bu oturumda açılmamış kilitli kategori kimlikleri.
  final Set<int> hiddenCategoryIds;
  final ValueChanged<int?> onSelected;
  final ValueChanged<int>? onLockedTap;
  final List<Widget> leading;
  final EdgeInsetsGeometry padding;

  Future<void> _openPicker(BuildContext context, Set<int> locked) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      barrierColor: hstreamBarrierColor(context),
      builder: (sheetContext) {
        final sc = sheetContext.hstreamColors;
        final text = Theme.of(sheetContext).textTheme;
        final l = AppLocalizations.of(sheetContext);
        final entries =
            <
              ({
                int? id,
                String name,
                IconData? icon,
                bool dimmed,
                bool selected,
              })
            >[
              (
                id: null,
                name: allLabel,
                icon: Symbols.apps_rounded,
                dimmed: false,
                selected: selectedCategoryId == null,
              ),
              for (final category in categories)
                (
                  id: category.id,
                  name: category.name,
                  icon: locked.contains(category.id)
                      ? Symbols.lock_rounded
                      : null,
                  dimmed: locked.contains(category.id),
                  selected:
                      !locked.contains(category.id) &&
                      selectedCategoryId == category.id,
                ),
            ];
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Material(
              color: sc.surface,
              borderRadius: BorderRadius.circular(HStreamTokens.radiusSheet),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Text(
                      l.categoryTitle,
                      style: text.titleLarge?.copyWith(color: sc.text),
                    ),
                  ),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 360),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                        itemCount: entries.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (itemContext, index) {
                          final entry = entries[index];
                          return HStreamFocusCard(
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              if (entry.id == null) {
                                onSelected(null);
                              } else if (locked.contains(entry.id)) {
                                onLockedTap?.call(entry.id!);
                              } else {
                                onSelected(entry.id);
                              }
                            },
                            autofocus: entry.selected,
                            selected: entry.selected,
                            semanticButton: false,
                            liftOnFocus: false,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            borderRadius: HStreamTokens.radiusButton,
                            backgroundColor: entry.selected
                                ? Color.alphaBlend(
                                    sc.accent.withValues(alpha: 0.12),
                                    sc.surface,
                                  )
                                : sc.surface,
                            normalBorderColor: entry.selected
                                ? sc.accent.withValues(alpha: 0.7)
                                : sc.border,
                            focusedBorderColor: sc.accent,
                            semanticLabel: entry.name,
                            child: Row(
                              children: [
                                if (entry.icon != null) ...[
                                  Icon(
                                    entry.icon,
                                    size: 20,
                                    color: entry.selected
                                        ? sc.accent
                                        : sc.muted,
                                    fill: entry.selected ? 1 : 0,
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: Text(
                                    entry.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodyLarge?.copyWith(
                                      color: entry.dimmed ? sc.muted : sc.text,
                                      fontWeight: entry.selected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (entry.selected) ...[
                                  const SizedBox(width: 8),
                                  Icon(
                                    Symbols.check_rounded,
                                    size: 18,
                                    color: sc.accent,
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final locked = hiddenCategoryIds.isNotEmpty
        ? hiddenCategoryIds
        : const <int>{};
    Category? selected;
    if (selectedCategoryId != null) {
      for (final category in categories) {
        if (category.id == selectedCategoryId) {
          selected = category;
          break;
        }
      }
    }
    final label = selected?.name ?? allLabel;
    final l = AppLocalizations.of(context);
    final isFiltered = selectedCategoryId != null;
    return Padding(
      padding: padding,
      // Geniş ekranlarda kategori kutusu tüm satıra yayılıp orantısız
      // görünmesin; solda, çiplerle aynı hizada ve sınırlı genişlikte kalır.
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: HStreamFocusCard(
            onTap: () => unawaited(_openPicker(context, locked)),
            liftOnFocus: false,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            borderRadius: HStreamTokens.radiusButton,
            backgroundColor: c.surface,
            focusedBackgroundColor: c.surfaceHigh,
            normalBorderColor: c.border,
            focusedBorderColor: c.accent,
            semanticLabel: '${l.categoryTitle}: $label',
            child: SizedBox(
              height: 42,
              child: Row(
                children: [
                  ...leading,
                  if (leading.isNotEmpty) const SizedBox(width: 8),
                  Icon(
                    Symbols.category_rounded,
                    size: 18,
                    color: isFiltered ? c.accent : c.muted,
                    fill: isFiltered ? 1 : 0,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelLarge?.copyWith(
                        color: c.text,
                        fontWeight: isFiltered
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Symbols.expand_more_rounded, size: 20, color: c.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Sayfalanan medya görünümü
// -----------------------------------------------------------------------------

/// İçerik düzeni: poster ızgarası ya da kanal listesi.
enum PagedLayout { grid, list }

/// Keyset sayfalama ile içerik yükleyen ızgara / liste görünümü.
///
/// - İlk yüklemede ve sayfa sonuna gelindiğinde anahtar tabanlı (keyset)
///   sayfalama yapar; 100 binlerce kanalda derin OFFSET taraması yapmaz.
/// - Aşağı çekerek yenileme desteklidir.
/// - Bu oturumda açılmamış kilitli kategorilerin içeriğini gizler.
class PagedMediaView extends ConsumerStatefulWidget {
  const PagedMediaView({
    super.key,
    required this.kind,
    this.categoryId,
    this.layout = PagedLayout.grid,
    this.emptyIcon = Symbols.inbox_rounded,
    this.emptyTitle = '',
    this.emptyMessage = '',
    this.limit = 60,
    this.onItemTap,
    this.itemBuilder,
    this.header,
    this.scrollPadding = const EdgeInsets.fromLTRB(16, 8, 16, 96),
    this.showBackToTop = true,
    this.progressByMediaId,
  });

  final MediaKind kind;
  final int? categoryId;
  final PagedLayout layout;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;
  final int limit;

  /// Varsayılan açma davranışını değiştirmek için.
  final void Function(BuildContext context, WidgetRef ref, MediaItem item)?
  onItemTap;

  /// Özel öğe oluşturucu; verilmezse varsayılan poster / kanal görünümü kullanılır.
  final Widget Function(
    BuildContext context,
    WidgetRef ref,
    MediaItem item,
    int index,
    List<MediaItem> visible,
  )?
  itemBuilder;

  /// Listenin/ızdaranın üstünde kaydırılan isteğe bağlı başlık.
  final List<Widget>? header;
  final EdgeInsets scrollPadding;
  final bool showBackToTop;
  final Map<int, double>? progressByMediaId;

  @override
  ConsumerState<PagedMediaView> createState() => _PagedMediaViewState();
}

class _PagedMediaViewState extends ConsumerState<PagedMediaView> {
  final ScrollController _scroll = ScrollController();
  final List<MediaItem> _items = [];
  MediaCursor? _cursor;
  bool _hasMore = true;
  bool _loadingInitial = true;
  bool _loadingMore = false;
  bool _showTop = false;
  Object? _error;
  Object? _moreError;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(reset: true));
  }

  @override
  void didUpdateWidget(covariant PagedMediaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind ||
        oldWidget.categoryId != widget.categoryId ||
        oldWidget.limit != widget.limit) {
      _resetAndLoad();
    }
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 500) {
      _loadMore();
    }
    final show = position.pixels > 700;
    if (show != _showTop && mounted) setState(() => _showTop = show);
  }

  void _resetAndLoad() {
    _requestId++;
    setState(() {
      _items.clear();
      _cursor = null;
      _hasMore = true;
      _error = null;
      _moreError = null;
      _loadingMore = false;
      _loadingInitial = true;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    unawaited(_load(reset: true));
  }

  Future<void> _load({required bool reset}) async {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) {
      if (mounted) {
        setState(() {
          _loadingInitial = false;
          _hasMore = false;
        });
      }
      return;
    }
    final requestId = ++_requestId;
    try {
      final page = await ref
          .read(catalogRepositoryProvider)
          .getMediaPage(
            profileId: profileId,
            kind: widget.kind,
            categoryId: widget.categoryId,
            after: reset ? null : _cursor,
            limit: widget.limit,
            excludedCategoryIds: ref.read(hiddenCategoryIdsProvider),
            hideAdult: ref.read(parentalLockUnknownProvider),
          );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        if (reset) {
          _items
            ..clear()
            ..addAll(page);
        } else {
          _items.addAll(page);
        }
        _cursor = page.isNotEmpty ? MediaCursor.fromItem(page.last) : _cursor;
        _hasMore = page.length >= widget.limit;
        _loadingInitial = false;
        _loadingMore = false;
        _error = null;
        _moreError = null;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loadingInitial = false;
        _loadingMore = false;
        if (reset) {
          _error = error;
        } else {
          _moreError = error;
        }
      });
    }
  }

  void _loadMore() {
    if (_loadingInitial || _loadingMore || !_hasMore) return;
    if (_moreError != null) return;
    setState(() => _loadingMore = true);
    unawaited(_load(reset: false));
  }

  Future<void> _refresh() async {
    _requestId++;
    setState(() {
      _items.clear();
      _cursor = null;
      _hasMore = true;
      _error = null;
      _moreError = null;
      _loadingMore = false;
      _loadingInitial = true;
    });
    await _load(reset: true);
  }

  void _scrollToTop() {
    if (!_scroll.hasClients) return;
    if (HStreamMotion.reduced(context)) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(
        0,
        duration: HStreamMotion.slow,
        curve: HStreamMotion.curve,
      );
    }
  }

  void _defaultOpen(BuildContext context, WidgetRef ref, MediaItem item) {
    if (widget.onItemTap != null) {
      widget.onItemTap!(context, ref, item);
      return;
    }
    switch (item.kind) {
      case MediaKind.movie:
        unawaited(showMovieDetailsSheet(context, ref, item));
      case MediaKind.series:
        unawaited(context.push('/series/${item.id}'));
      case MediaKind.live:
      case MediaKind.episode:
        unawaited(launchSingleItem(context, ref, item: item));
    }
  }

  Widget _buildDefaultItem(
    BuildContext context,
    WidgetRef ref,
    MediaItem item,
    int index,
    List<MediaItem> visible,
  ) {
    final profileId = ref.watch(activeProfileIdProvider);
    final l = AppLocalizations.of(context);
    if (widget.layout == PagedLayout.list) {
      final favorites = profileId == null
          ? const <int>{}
          : ref.watch(favoriteIdsStreamProvider(profileId)).value ??
                const <int>{};
      return HStreamChannelTile(
        item: item,
        isFavorite: favorites.contains(item.id),
        onTap: () {
          if (widget.onItemTap != null) {
            widget.onItemTap!(context, ref, item);
          } else if (item.kind == MediaKind.live) {
            unawaited(launchPlayer(context, ref, items: visible, index: index));
          } else {
            // Liste düzeninde de ızgarayla aynı davranış: film ayrıntısı,
            // dizi ayrıntı sayfası açılır; doğrudan oynatıcıya girilmez.
            _defaultOpen(context, ref, item);
          }
        },
        onToggleFavorite: profileId == null
            ? null
            : () => unawaited(
                ref
                    .read(catalogRepositoryProvider)
                    .toggleFavorite(profileId, item.id),
              ),
        trailing: widget.onItemTap != null
            ? HStreamIconButton(
                icon: Symbols.play_arrow_rounded,
                tooltip: l.play,
                filled: true,
                onPressed: () => widget.onItemTap!(context, ref, item),
              )
            : null,
      );
    }
    return HStreamPosterCard(
      item: item,
      progress: widget.progressByMediaId?[item.id],
      onTap: () {
        if (item.kind == MediaKind.live) {
          if (widget.onItemTap != null) {
            widget.onItemTap!(context, ref, item);
          } else {
            unawaited(launchPlayer(context, ref, items: visible, index: index));
          }
        } else {
          _defaultOpen(context, ref, item);
        }
      },
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: HStreamEmptyState(
        icon: widget.emptyIcon,
        title: widget.emptyTitle.isEmpty ? l.errorEmpty : widget.emptyTitle,
        message: widget.emptyMessage.isEmpty
            ? l.searchEmptyMessage
            : widget.emptyMessage,
        action: HStreamButton(
          label: l.retry,
          icon: Symbols.refresh_rounded,
          variant: HStreamButtonVariant.secondary,
          onPressed: () => _resetAndLoad(),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: HStreamErrorView(
        title: l.errorGeneric,
        message: l.errorNetwork,
        onRetry: () => _resetAndLoad(),
        retryLabel: l.retry,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileId = ref.watch(activeProfileIdProvider);
    // Profil değişince eski profilin listesi ekranda kalmamalı (kilitli
    // kategoriler yeni profilin kilidine göre süzülemezdi).
    ref.listen<int?>(activeProfileIdProvider, (previous, next) {
      if (previous != next) _resetAndLoad();
    });
    final hidden = ref.watch(hiddenCategoryIdsProvider);
    final lockUnknown = ref.watch(parentalLockUnknownProvider);

    // Kaynaklar değiştiğinde (yeni kaynak / yeniden eşitleme) listeyi tazele.
    if (profileId != null) {
      ref.listen<AsyncValue<List<Source>>>(sourcesStreamProvider(profileId), (
        previous,
        next,
      ) {
        final before = previous?.value;
        final after = next.value;
        if (after == null) return;
        if (before == null) return;
        if (identical(before, after)) return;
        final changed =
            before.length != after.length ||
            before.any((s) {
              final match = after.where((n) => n.id == s.id);
              return match.isEmpty ||
                  match.first.lastSyncedAt != s.lastSyncedAt;
            });
        if (changed) {
          Future<void>.microtask(() {
            if (mounted) _resetAndLoad();
          });
        }
      });
    }

    final visible = [
      for (final item in _items)
        if (item.categoryId == null || !hidden.contains(item.categoryId))
          if (!(lockUnknown && item.isAdult)) item,
    ];

    final Widget body;
    if (_loadingInitial && _items.isEmpty) {
      body = const SliverFillRemaining(
        hasScrollBody: false,
        child: HStreamLoadingView(),
      );
    } else if (_error != null && _items.isEmpty) {
      body = _buildError(context);
    } else if (visible.isEmpty && !_hasMore) {
      body = _buildEmpty(context);
    } else if (widget.layout == PagedLayout.list) {
      body = SliverPadding(
        padding: widget.scrollPadding,
        sliver: SliverList.separated(
          itemCount:
              visible.length + (_loadingMore || _moreError != null ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (itemContext, index) {
            if (index >= visible.length) return _buildFooter(context);
            final item = visible[index];
            final child = widget.itemBuilder != null
                ? widget.itemBuilder!(itemContext, ref, item, index, visible)
                : _buildDefaultItem(itemContext, ref, item, index, visible);
            return RepaintBoundary(child: child);
          },
        ),
      );
    } else {
      body = SliverPadding(
        padding: widget.scrollPadding,
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 180,
            mainAxisExtent: 296,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
          ),
          delegate: SliverChildBuilderDelegate(childCount: visible.length, (
            itemContext,
            index,
          ) {
            final item = visible[index];
            final child = widget.itemBuilder != null
                ? widget.itemBuilder!(itemContext, ref, item, index, visible)
                : _buildDefaultItem(itemContext, ref, item, index, visible);
            return RepaintBoundary(child: child);
          }),
        ),
      );
    }

    final content = CustomScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (widget.header != null) ...widget.header!,
        body,
        if (!_loadingInitial &&
            _items.isNotEmpty &&
            (_loadingMore ||
                _moreError != null ||
                widget.layout == PagedLayout.grid))
          SliverToBoxAdapter(child: _buildFooter(context)),
      ],
    );

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _refresh,
          color: context.hstreamColors.accent,
          backgroundColor: context.hstreamColors.surface,
          child: content,
        ),
        if (widget.showBackToTop && _showTop)
          Positioned(
            right: 16,
            bottom: 16,
            child: HStreamIconButton(
              icon: Symbols.arrow_upward_rounded,
              tooltip: AppLocalizations.of(context).backToTop,
              filled: true,
              onPressed: _scrollToTop,
            ),
          ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    if (_loadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HStreamLoaderSpinner(size: 20),
              const SizedBox(width: 10),
              Text(
                l.loadingMore,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: c.muted),
              ),
            ],
          ),
        ),
      );
    }
    if (_moreError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: HStreamButton(
            label: l.retry,
            icon: Symbols.refresh_rounded,
            variant: HStreamButtonVariant.secondary,
            onPressed: () {
              setState(() => _moreError = null);
              _loadMore();
            },
          ),
        ),
      );
    }
    return const SizedBox(height: 24);
  }
}
