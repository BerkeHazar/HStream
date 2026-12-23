import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/motion/hstream_motion.dart';
import '../core/platform/hstream_haptics.dart';
import '../core/theme/hstream_colors.dart';
import '../core/theme/hstream_theme.dart';
import '../core/widgets/hstream_focus_card.dart';
import '../core/widgets/hstream_logo.dart';
import '../features/updater/data/update_service.dart';
import '../features/updater/presentation/update_dialog.dart';
import '../l10n/gen/app_localizations.dart';
import 'providers.dart';
import 'router.dart';

/// Uyarlanabilir uygulama kabuğu.
///
/// - Telefon: alt gezinme çubuğu (Ana Sayfa, Canlı, Filmler, Diziler,
///   Ayarlar).
/// - Tablet: solda dar simge menüsü (tüm bölümler).
/// - Geniş ekran / Android TV: solda tüm bölümleri gösteren geniş yan menü.
///
/// Her iki düzen de D-pad ile odaklanabilir kartlar kullanır. TV'de ilk odak
/// seçili menü öğesine verilir. Kabuk ilk açıldığında sessizce güncelleme
/// denetlenir; yeni sürüm varsa güncelleme penceresi gösterilir.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  static const List<int> _phoneTabs = [
    HStreamTabs.home,
    HStreamTabs.live,
    HStreamTabs.movies,
    HStreamTabs.series,
    HStreamTabs.settings,
  ];

  bool _updateCheckStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_checkForUpdate());
    });
  }

  /// Açılışta bir kez güncelleme denetler. Hata veya güncelleme yokluğu
  /// kullanıcıya gösterilmez.
  Future<void> _checkForUpdate() async {
    if (_updateCheckStarted || !mounted) return;
    _updateCheckStarted = true;
    final check = ref.read(launchUpdateCheckProvider);
    UpdateInfo? info;
    try {
      info = await check();
    } catch (_) {
      return;
    }
    if (!mounted || info == null) return;
    await showUpdateDialog(context, info);
  }

  void _go(int branch) {
    final shell = widget.navigationShell;
    shell.goBranch(
      branch,
      initialLocation: branch == shell.currentIndex,
    );
  }

  List<_Destination> _destinations(AppLocalizations l) => [
    _Destination(HStreamTabs.home, Icons.home_outlined, Icons.home, l.navHome),
    _Destination(
      HStreamTabs.live,
      Icons.live_tv_outlined,
      Icons.live_tv,
      l.navLive,
    ),
    _Destination(
      HStreamTabs.movies,
      Icons.movie_outlined,
      Icons.movie,
      l.navMovies,
    ),
    _Destination(
      HStreamTabs.series,
      Icons.video_library_outlined,
      Icons.video_library,
      l.navSeries,
    ),
    _Destination(
      HStreamTabs.guide,
      Icons.calendar_view_week_outlined,
      Icons.calendar_view_week,
      l.navGuide,
    ),
    _Destination(
      HStreamTabs.search,
      Icons.search_outlined,
      Icons.search,
      l.navSearch,
    ),
    _Destination(
      HStreamTabs.settings,
      Icons.settings_outlined,
      Icons.settings,
      l.navSettings,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final size = MediaQuery.sizeOf(context);
    final isTv = ref.watch(isTvDeviceProvider);
    final useRail =
        isTv ||
        size.shortestSide >= HStreamTokens.tabletBreakpoint ||
        size.width >= HStreamTokens.wideBreakpoint;
    final expandedRail = isTv || size.width >= HStreamTokens.tvBreakpoint;
    final destinations = _destinations(l);
    final current = widget.navigationShell.currentIndex;

    final content = widget.navigationShell;
    // Geri tuşu: ana sekmede değilken önce Ana Sayfa'ya döner; yalnızca Ana
    // Sayfa'dayken uygulamadan çıkar.
    Widget withBackHandling(Widget child) {
      return BackButtonListener(
        onBackButtonPressed: () async {
          // Üstte açık bir rota varsa (oynatıcı, ayarlar alt sayfası, dizi
          // ayrıntısı...) önce onu kapat; arkadaki sekmeyi değiştirme.
          if (ModalRoute.of(context)?.isCurrent != true) return false;
          if (current == HStreamTabs.home) return false;
          _go(HStreamTabs.home);
          return true;
        },
        child: child,
      );
    }

    if (useRail) {
      return withBackHandling(
        Scaffold(
          backgroundColor: c.background,
          body: Row(
            children: [
              _SideRail(
                destinations: destinations,
                currentIndex: current,
                onSelect: _go,
                compact: !expandedRail,
                autofocusCurrent: isTv,
              ),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: true,
                  child: content,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return withBackHandling(
      Scaffold(
        backgroundColor: c.background,
        body: content,
        bottomNavigationBar: _BottomBar(
          destinations: [
            for (final tab in _phoneTabs)
              destinations.firstWhere((d) => d.branch == tab),
          ],
          currentIndex: current,
          onSelect: _go,
        ),
      ),
    );
  }
}

class _Destination {
  const _Destination(this.branch, this.icon, this.selectedIcon, this.label);

  final int branch;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Telefon alt gezinme çubuğu: düz yüzey, seçili öğe vurgu renkli.
///
/// Öğeler sabit yüksekliktedir; basıldığında kart çerçevesi veya yüzey
/// kutusu belirmez. Yalnızca simgenin arkasındaki küçük hap ve simge ölçeği
/// yumuşakça değişir; böylece çubuk zıplamaz, dokunuş çubuğun parçası gibi
/// hissettirir.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<_Destination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border, width: 1)),
      ),
      child: Material(
        color: hstreamTransparent,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: [
                for (final d in destinations)
                  Expanded(
                    child: _BottomItem(
                      key: ValueKey('nav_item_${d.branch}'),
                      destination: d,
                      selected: d.branch == currentIndex,
                      onTap: () => onSelect(d.branch),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomItem extends StatefulWidget {
  const _BottomItem({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_BottomItem> createState() => _BottomItemState();
}

class _BottomItemState extends State<_BottomItem> {
  bool _pressed = false;
  bool _focused = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final selected = widget.selected;
    final fg = selected ? c.accent : c.muted;
    final duration = HStreamMotion.of(context, HStreamMotion.fast);
    final pillColor = selected
        ? c.accent.withValues(alpha: _pressed ? 0.26 : 0.15)
        : (_pressed
              ? c.surfaceHigh.withValues(alpha: 0.9)
              : hstreamTransparent);
    return Semantics(
      button: true,
      selected: selected,
      label: widget.destination.label,
      child: InkWell(
        onTap: () {
          HStreamHaptics.tap();
          widget.onTap();
        },
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onFocusChange: (value) {
          if (_focused != value && mounted) setState(() => _focused = value);
        },
        splashFactory: NoSplash.splashFactory,
        highlightColor: hstreamTransparent,
        hoverColor: hstreamTransparent,
        focusColor: hstreamTransparent,
        borderRadius: BorderRadius.circular(HStreamTokens.radiusButton),
        // Kenarlık her zaman aynı kalınlıkta çizilir (normalde şeffaf);
        // odak halkası belirdiğinde içerik kaymaz ve çubuk titremez.
        child: AnimatedContainer(
          duration: duration,
          curve: HStreamMotion.curve,
          height: 52,
          decoration: BoxDecoration(
            color: _focused
                ? c.surfaceHigh.withValues(alpha: 0.7)
                : hstreamTransparent,
            borderRadius: BorderRadius.circular(HStreamTokens.radiusButton),
            border: Border.all(
              color: _focused ? c.accent : hstreamTransparent,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: _pressed ? 0.9 : 1.0,
                duration: duration,
                curve: HStreamMotion.curve,
                child: AnimatedContainer(
                  duration: duration,
                  curve: HStreamMotion.curve,
                  width: 42,
                  height: 26,
                  decoration: BoxDecoration(
                    color: pillColor,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: duration,
                      switchInCurve: HStreamMotion.curve,
                      switchOutCurve: HStreamMotion.curve,
                      transitionBuilder: (child, animation) =>
                          FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween<double>(
                                begin: 0.86,
                                end: 1.0,
                              ).animate(animation),
                              child: child,
                            ),
                          ),
                      child: Icon(
                        selected
                            ? widget.destination.selectedIcon
                            : widget.destination.icon,
                        key: ValueKey(selected),
                        size: 21,
                        color: fg,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 15,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    curve: HStreamMotion.curve,
                    style:
                        text.labelSmall?.copyWith(
                          color: fg,
                          // Seçimde kalınlık değişmez; etiket genişliği ve
                          // FittedBox ölçeği sabit kalır.
                          fontWeight: FontWeight.w600,
                        ) ??
                        const TextStyle(fontWeight: FontWeight.w600),
                    child: Text(widget.destination.label, maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yan menü. [compact] true iken tabletler için dar simge menüsü, false iken
/// TV / geniş ekran için başlıklı geniş menü gösterilir.
class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
    required this.compact,
    required this.autofocusCurrent,
  });

  final List<_Destination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool compact;
  final bool autofocusCurrent;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return Container(
      width: compact ? 92 : 224,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.border, width: 1)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: compact
                  ? const EdgeInsets.fromLTRB(8, 18, 8, 14)
                  : const EdgeInsets.fromLTRB(18, 20, 18, 18),
              child: Align(
                alignment: compact ? Alignment.center : Alignment.centerLeft,
                child: compact
                    ? const HStreamLogo(markSize: 24, showWordmark: false)
                    : const FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: HStreamLogo(
                          markSize: 24,
                          wordmarkSize: 18,
                          gap: 7,
                        ),
                      ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10),
                children: [
                  for (final d in destinations) ...[
                    HStreamFocusCard(
                      key: ValueKey('rail_item_${d.branch}'),
                      onTap: () => onSelect(d.branch),
                      selected: d.branch == currentIndex,
                      autofocus: autofocusCurrent && d.branch == currentIndex,
                      liftOnFocus: false,
                      backgroundColor: d.branch == currentIndex
                          ? c.accent.withValues(alpha: 0.12)
                          : hstreamTransparent,
                      focusedBackgroundColor: d.branch == currentIndex
                          ? c.accent.withValues(alpha: 0.2)
                          : c.surfaceHigh.withValues(alpha: 0.7),
                      normalBorderColor: hstreamTransparent,
                      focusedBorderColor: c.accent,
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 4 : 14,
                        vertical: compact ? 10 : 12,
                      ),
                      borderRadius: compact
                          ? HStreamTokens.radiusCard
                          : HStreamTokens.radiusButton,
                      semanticLabel: d.label,
                      child: compact
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  d.branch == currentIndex
                                      ? d.selectedIcon
                                      : d.icon,
                                  size: 22,
                                  color: d.branch == currentIndex
                                      ? c.accent
                                      : c.muted,
                                ),
                                const SizedBox(height: 5),
                                SizedBox(
                                  height: 14,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      d.label,
                                      maxLines: 1,
                                      style: text.labelSmall?.copyWith(
                                        color: d.branch == currentIndex
                                            ? c.accent
                                            : c.muted,
                                        fontWeight: d.branch == currentIndex
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Icon(
                                  d.branch == currentIndex
                                      ? d.selectedIcon
                                      : d.icon,
                                  size: 22,
                                  color: d.branch == currentIndex
                                      ? c.accent
                                      : c.muted,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    d.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.titleSmall?.copyWith(
                                      color: d.branch == currentIndex
                                          ? c.accent
                                          : c.muted,
                                      fontWeight: d.branch == currentIndex
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
