import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../player/presentation/playback_launcher.dart';

/// Yayın akışı olan (tvgId dolu) canlı kanallar.
final guideChannelsProvider = FutureProvider.autoDispose
    .family<List<MediaItem>, int>((ref, profileId) async {
      ref.watch(catalogChangesProvider);
      return ref.watch(catalogRepositoryProvider).getGuideChannels(profileId);
    });

/// Verilen zaman aralığındaki programlar (kanal kimlikleri küçük harf).
final guideProgrammesProvider = StreamProvider.autoDispose
    .family<
      List<EpgProgramme>,
      ({int profileId, DateTime from, DateTime to})
    >((ref, arg) {
      final channels =
          ref.watch(guideChannelsProvider(arg.profileId)).value ??
          const <MediaItem>[];
      final ids = {
        for (final channel in channels)
          if (channel.tvgId != null && channel.tvgId!.trim().isNotEmpty)
            channel.tvgId!.trim().toLowerCase(),
      };
      return ref
          .watch(epgRepositoryProvider)
          .watchProgrammes(ids, arg.from, arg.to);
    });

/// EPG ızgarası: yatay zaman çizelgesi, kanal sütunu, şimdi/ilerleme.
///
/// Programlar 6 saatlik bir pencere için yüklenir. Satırlar tembel oluşturulur;
/// kanal sütunu ile satırların dikey kaydırması eşlenir.
class GuideScreen extends ConsumerStatefulWidget {
  const GuideScreen({super.key});

  @override
  ConsumerState<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends ConsumerState<GuideScreen> {
  static const double _channelColWidth = 172;
  static const double _rowHeight = 68;
  static const double _headerHeight = 40;
  static const double _pxPerMinute = 4.0;
  static const double _halfHourWidth = 30 * _pxPerMinute;

  late DateTime _windowStart;
  late DateTime _windowEnd;
  late DateTime _now;

  final ScrollController _hCtrl = ScrollController();
  final ScrollController _leftV = ScrollController();
  final ScrollController _rightV = ScrollController();
  bool _syncingV = false;
  bool _refreshing = false;
  bool _scrolledToNow = false;

  @override
  void initState() {
    super.initState();
    _resetWindow();
    _leftV.addListener(_onLeftScroll);
    _rightV.addListener(_onRightScroll);
  }

  @override
  void dispose() {
    _hCtrl.dispose();
    _leftV.dispose();
    _rightV.dispose();
    super.dispose();
  }

  /// Pencereyi şimdiki saati 30 dakikalık dilime yuvarlayıp 30 dk geriden
  /// başlatır ve 6 saat ileri taşır.
  void _resetWindow() {
    final now = DateTime.now();
    final floored = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute < 30 ? 0 : 30,
    );
    _now = now;
    _windowStart = floored.subtract(const Duration(minutes: 30));
    _windowEnd = _windowStart.add(const Duration(hours: 6));
  }

  void _scrollToNow() {
    if (!_hCtrl.hasClients) return;
    final offset = _now.difference(_windowStart).inMinutes * _pxPerMinute;
    final target = (offset - 120).clamp(0.0, _hCtrl.position.maxScrollExtent);
    if (HStreamMotion.reduced(context)) {
      _hCtrl.jumpTo(target);
    } else {
      _hCtrl.animateTo(
        target,
        duration: HStreamMotion.slow,
        curve: HStreamMotion.curve,
      );
    }
  }

  void _onLeftScroll() {
    if (_syncingV || !_rightV.hasClients) return;
    _syncingV = true;
    _rightV.jumpTo(_clampOffset(_rightV, _leftV.offset));
    _syncingV = false;
  }

  void _onRightScroll() {
    if (_syncingV || !_leftV.hasClients) return;
    _syncingV = true;
    _leftV.jumpTo(_clampOffset(_leftV, _rightV.offset));
    _syncingV = false;
  }

  double _clampOffset(ScrollController ctrl, double value) {
    final position = ctrl.position;
    return value.clamp(0.0, position.maxScrollExtent);
  }

  Future<void> _refreshGuide() async {
    if (_refreshing) return;
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final l = AppLocalizations.of(context);
    final sync = ref.read(syncServiceProvider);
    final sources = await ref
        .read(databaseProvider)
        .sourceDao
        .getByProfile(profileId);
    final eligible = [
      for (final s in sources)
        if (s.kind == SourceKind.xtream ||
            (s.epgUrl != null && s.epgUrl!.trim().isNotEmpty))
          s,
    ];
    if (!mounted) return;
    if (eligible.isEmpty) {
      showHStreamSnack(context, l.noEpgSources);
      return;
    }
    setState(() => _refreshing = true);
    var total = 0;
    var succeeded = 0;
    for (final source in eligible) {
      try {
        total += await sync.refreshEpg(source.id);
        succeeded++;
      } catch (_) {
        // Bir kaynağın hatası diğerlerini engellemez.
      }
    }
    if (!mounted) return;
    setState(() {
      _refreshing = false;
      _resetWindow();
    });
    if (succeeded > 0) {
      showHStreamSnack(context, l.guideRefreshed(total));
    } else {
      showHStreamSnack(context, l.guideRefreshFailed);
    }
  }

  Future<void> _showProgramDetails(
    BuildContext pageContext,
    WidgetRef pageRef,
    MediaItem channel,
    EpgProgramme? programme,
  ) {
    return showModalBottomSheet<void>(
      context: pageContext,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      barrierColor: hstreamBarrierColor(pageContext),
      builder: (sheetContext) {
        final c = sheetContext.hstreamColors;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Material(
              color: c.surface,
              borderRadius: BorderRadius.circular(HStreamTokens.radiusSheet),
              clipBehavior: Clip.antiAlias,
              child: _ProgramDetailsSheet(
                channel: channel,
                programme: programme,
                pageContext: pageContext,
                pageRef: pageRef,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final profileId = ref.watch(activeProfileIdProvider);

    // Dakikalık saat: "şimdi" çizgisini tazele; pencere dışına çıkıldıysa
    // pencereyi kaydır.
    ref.listen<AsyncValue<DateTime>>(minuteTickProvider, (_, next) {
      final tick = next.value;
      if (tick == null || !mounted) return;
      if (tick.isBefore(_windowStart) || !tick.isBefore(_windowEnd)) {
        setState(_resetWindow);
      } else {
        setState(() => _now = tick);
      }
    });

    if (profileId == null) {
      return const ColoredBox(
        color: Colors.transparent,
        child: Center(child: HStreamLoadingView()),
      );
    }

    final channelsAsync = ref.watch(guideChannelsProvider(profileId));

    return ColoredBox(
      color: c.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: l.guideTitle,
              actions: [
                HStreamButton(
                  label: _refreshing ? l.guideRefreshing : l.refreshGuide,
                  icon: _refreshing ? null : Icons.refresh,
                  busy: _refreshing,
                  variant: HStreamButtonVariant.secondary,
                  onPressed: _refreshing
                      ? null
                      : () => unawaited(_refreshGuide()),
                ),
              ],
            ),
            Expanded(
              child: channelsAsync.when(
                loading: () => const Center(child: HStreamLoadingView()),
                error: (_, _) => HStreamEmptyState(
                  icon: Icons.error_outline,
                  title: l.errorGeneric,
                  message: l.errorNetwork,
                  action: HStreamButton(
                    label: l.retry,
                    icon: Icons.refresh,
                    variant: HStreamButtonVariant.secondary,
                    onPressed: () =>
                        ref.invalidate(guideChannelsProvider(profileId)),
                  ),
                ),
                data: (channels) {
                  if (channels.isEmpty) {
                    return HStreamEmptyState(
                      icon: Icons.calendar_view_week_outlined,
                      title: l.guideNoChannels,
                      message: l.guideNoChannelsMessage,
                    );
                  }
                  final programmesAsync = ref.watch(
                    guideProgrammesProvider((
                      profileId: profileId,
                      from: _windowStart,
                      to: _windowEnd,
                    )),
                  );
                  final programmes = programmesAsync.value;
                  if (programmes == null) {
                    return const Center(child: HStreamLoadingView());
                  }
                  final byChannel = <String, List<EpgProgramme>>{};
                  for (final p in programmes) {
                    byChannel.putIfAbsent(p.channelId, () => []).add(p);
                  }
                  final hasAny = channels.any(
                    (ch) => (byChannel[ch.tvgId?.trim().toLowerCase()] ?? [])
                        .isNotEmpty,
                  );
                  if (!hasAny) {
                    return HStreamEmptyState(
                      icon: Icons.calendar_view_week_outlined,
                      title: l.guideEmptyTitle,
                      message: l.guideEmptyMessage,
                      action: HStreamButton(
                        label: l.refreshGuide,
                        icon: Icons.refresh,
                        busy: _refreshing,
                        onPressed: _refreshing
                            ? null
                            : () => unawaited(_refreshGuide()),
                      ),
                    );
                  }
                  if (!_scrolledToNow) {
                    _scrolledToNow = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _scrollToNow();
                    });
                  }
                  return _buildGrid(
                    context,
                    l,
                    channels,
                    byChannel,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid(
    BuildContext context,
    AppLocalizations l,
    List<MediaItem> channels,
    Map<String, List<EpgProgramme>> byChannel,
  ) {
    final c = context.hstreamColors;
    final totalMinutes = _windowEnd.difference(_windowStart).inMinutes;
    final totalWidth = totalMinutes * _pxPerMinute;
    final nowOffset = _now.difference(_windowStart).inMinutes * _pxPerMinute;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bodyHeight = (constraints.maxHeight - _headerHeight).clamp(
          0.0,
          double.infinity,
        );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _channelColWidth,
              child: Column(
                children: [
                  Container(
                    height: _headerHeight,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border(
                        bottom: BorderSide(color: c.border, width: 1),
                        right: BorderSide(color: c.border, width: 1),
                      ),
                    ),
                    child: HStreamMonoText(
                      l.typeLive,
                      fontSize: 11,
                      color: c.muted,
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: _leftV,
                      itemExtent: _rowHeight,
                      itemCount: channels.length,
                      itemBuilder: (context, index) {
                        final channel = channels[index];
                        final list =
                            byChannel[channel.tvgId?.trim().toLowerCase()] ??
                            const <EpgProgramme>[];
                        EpgProgramme? current;
                        for (final p in list) {
                          if (!p.start.isAfter(_now) && p.end.isAfter(_now)) {
                            current = p;
                            break;
                          }
                        }
                        return _ChannelCell(
                          channel: channel,
                          currentTitle: current?.title,
                          width: _channelColWidth,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Scrollbar(
                controller: _hCtrl,
                child: SingleChildScrollView(
                  controller: _hCtrl,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: totalWidth,
                    height: constraints.maxHeight,
                    child: Column(
                      children: [
                        SizedBox(
                          height: _headerHeight,
                          child: _TimelineHeader(
                            windowStart: _windowStart,
                            windowEnd: _windowEnd,
                            pxPerMinute: _pxPerMinute,
                            halfHourWidth: _halfHourWidth,
                            nowOffset: nowOffset,
                          ),
                        ),
                        SizedBox(
                          height: bodyHeight,
                          child: ListView.builder(
                            controller: _rightV,
                            itemExtent: _rowHeight,
                            itemCount: channels.length,
                            itemBuilder: (context, index) {
                              final channel = channels[index];
                              final list =
                                  byChannel[channel.tvgId
                                      ?.trim()
                                      .toLowerCase()] ??
                                  const <EpgProgramme>[];
                              return _ProgrammeRow(
                                channel: channel,
                                programmes: list,
                                windowStart: _windowStart,
                                windowEnd: _windowEnd,
                                pxPerMinute: _pxPerMinute,
                                halfHourWidth: _halfHourWidth,
                                totalWidth: totalWidth,
                                now: _now,
                                nowOffset: nowOffset,
                                onTap: (programme) => unawaited(
                                  _showProgramDetails(
                                    context,
                                    ref,
                                    channel,
                                    programme,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Zaman çizelgesi başlığı: yarım saatlik etiketler ve şimdi işareti.
class _TimelineHeader extends StatelessWidget {
  const _TimelineHeader({
    required this.windowStart,
    required this.windowEnd,
    required this.pxPerMinute,
    required this.halfHourWidth,
    required this.nowOffset,
  });

  final DateTime windowStart;
  final DateTime windowEnd;
  final double pxPerMinute;
  final double halfHourWidth;
  final double nowOffset;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final localizations = MaterialLocalizations.of(context);
    final always24 = MediaQuery.alwaysUse24HourFormatOf(context);
    final totalMinutes = windowEnd.difference(windowStart).inMinutes;
    final labels = <Widget>[];
    for (var m = 0; m <= totalMinutes; m += 30) {
      final time = windowStart.add(Duration(minutes: m));
      labels.add(
        Positioned(
          left: m * pxPerMinute + 8,
          top: 0,
          bottom: 0,
          child: Center(
            child: HStreamMonoText(
              localizations.formatTimeOfDay(
                TimeOfDay.fromDateTime(time),
                alwaysUse24HourFormat: always24,
              ),
              fontSize: 11,
              color: c.muted,
            ),
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border, width: 1)),
      ),
      child: Stack(children: labels),
    );
  }
}

/// Sol kanal sütunu hücresi: logo, ad, numara ve varsa şimdiki program.
class _ChannelCell extends StatelessWidget {
  const _ChannelCell({
    required this.channel,
    required this.currentTitle,
    required this.width,
  });

  final MediaItem channel;
  final String? currentTitle;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.background,
        border: Border(
          bottom: BorderSide(color: c.border, width: 1),
          right: BorderSide(color: c.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          HStreamNetworkImage(
            url: channel.logo,
            width: 40,
            height: 28,
            fit: BoxFit.contain,
            cacheWidth: 120,
            borderRadius: BorderRadius.circular(5),
            fallbackIcon: Icons.live_tv_outlined,
            fallbackIconSize: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    if (channel.channelNumber != null) ...[
                      HStreamMonoText(
                        '${channel.channelNumber}',
                        fontSize: 10,
                        color: c.muted,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        channel.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: c.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (currentTitle != null && currentTitle!.trim().isNotEmpty)
                  Text(
                    currentTitle!.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(color: c.muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tek kanal satırı: zaman çizelgesi üzerindeki program blokları.
class _ProgrammeRow extends StatelessWidget {
  const _ProgrammeRow({
    required this.channel,
    required this.programmes,
    required this.windowStart,
    required this.windowEnd,
    required this.pxPerMinute,
    required this.halfHourWidth,
    required this.totalWidth,
    required this.now,
    required this.nowOffset,
    required this.onTap,
  });

  final MediaItem channel;
  final List<EpgProgramme> programmes;
  final DateTime windowStart;
  final DateTime windowEnd;
  final double pxPerMinute;
  final double halfHourWidth;
  final double totalWidth;
  final DateTime now;
  final double nowOffset;
  final ValueChanged<EpgProgramme> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final localizations = MaterialLocalizations.of(context);
    final always24 = MediaQuery.alwaysUse24HourFormatOf(context);
    String time(Duration d) {
      final t = windowStart.add(d);
      return localizations.formatTimeOfDay(
        TimeOfDay.fromDateTime(t),
        alwaysUse24HourFormat: always24,
      );
    }

    final children = <Widget>[];
    // Yarım saatlik dikey kılavuz çizgileri.
    for (var x = halfHourWidth; x < totalWidth; x += halfHourWidth) {
      children.add(
        Positioned(
          left: x,
          top: 0,
          bottom: 0,
          child: ColoredBox(
            color: c.track,
            child: const SizedBox(width: 1),
          ),
        ),
      );
    }
    for (final p in programmes) {
      final start = p.start.isBefore(windowStart) ? windowStart : p.start;
      final end = p.end.isAfter(windowEnd) ? windowEnd : p.end;
      if (!end.isAfter(start)) continue;
      final left = start.difference(windowStart).inMilliseconds / 60000.0;
      final right = end.difference(windowStart).inMilliseconds / 60000.0;
      final width = ((right - left) * pxPerMinute - 4).clamp(24.0, totalWidth);
      final isNow = !p.start.isAfter(now) && p.end.isAfter(now);
      children.add(
        Positioned(
          left: left * pxPerMinute + 2,
          top: 4,
          bottom: 4,
          width: width,
          child: HStreamFocusCard(
            onTap: () => onTap(p),
            selected: isNow,
            liftOnFocus: false,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            borderRadius: 10,
            backgroundColor: isNow ? c.surfaceHigh : c.surface,
            normalBorderColor: isNow
                ? c.accent.withValues(alpha: 0.5)
                : c.border,
            focusedBorderColor: c.accent,
            semanticLabel: p.title,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  p.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                HStreamMonoText(
                  '${time(start.difference(windowStart))} – '
                  '${time(end.difference(windowStart))}',
                  fontSize: 10,
                  color: c.muted,
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (nowOffset >= 0 && nowOffset <= totalWidth) {
      children.add(
        Positioned(
          left: nowOffset,
          top: 0,
          bottom: 0,
          child: IgnorePointer(
            child: ColoredBox(
              color: c.accent,
              child: const SizedBox(width: 2),
            ),
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(bottom: BorderSide(color: c.border, width: 1)),
      ),
      child: Stack(clipBehavior: Clip.hardEdge, children: children),
    );
  }
}

/// Program ayrıntı sayfası: saat, açıklama ve kanalı izleme düğmesi.
class _ProgramDetailsSheet extends ConsumerWidget {
  const _ProgramDetailsSheet({
    required this.channel,
    required this.programme,
    required this.pageContext,
    required this.pageRef,
  });

  final MediaItem channel;
  final EpgProgramme? programme;
  final BuildContext pageContext;
  final WidgetRef pageRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final localizations = MaterialLocalizations.of(context);
    final always24 = MediaQuery.alwaysUse24HourFormatOf(context);
    String clock(DateTime t) =>
        localizations.formatTimeOfDay(TimeOfDay.fromDateTime(t.toLocal()),
            alwaysUse24HourFormat: always24);
    final p = programme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              HStreamNetworkImage(
                url: channel.logo,
                width: 56,
                height: 40,
                fit: BoxFit.contain,
                cacheWidth: 160,
                borderRadius: BorderRadius.circular(6),
                fallbackIcon: Icons.live_tv_outlined,
                fallbackIconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    if (channel.channelNumber != null)
                      HStreamMonoText(
                        '#${channel.channelNumber}',
                        fontSize: 11,
                        color: c.muted,
                      ),
                  ],
                ),
              ),
              HStreamTag(l.typeLive),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            p?.title ?? l.programDetails,
            style: text.titleLarge,
          ),
          if (p != null) ...[
            const SizedBox(height: 6),
            HStreamMonoText(
              '${clock(p.start.toLocal())} – ${clock(p.end.toLocal())}',
              fontSize: 12,
              color: c.muted,
            ),
            if (p.category != null && p.category!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: HStreamTag(p.category!.trim()),
              ),
            ],
            if (p.description != null && p.description!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                p.description!.trim(),
                style: text.bodyMedium?.copyWith(color: c.muted, height: 1.45),
              ),
            ],
          ],
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: HStreamButton(
              label: l.watchChannel,
              icon: Icons.play_arrow,
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(
                  launchSingleItem(pageContext, pageRef, item: channel),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
