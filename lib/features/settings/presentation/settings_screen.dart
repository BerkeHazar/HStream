import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/app_preferences.dart';
import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/platform/hstream_haptics.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'settings_widgets.dart';

/// Ayarlar ana sayfası: görünüm, oynatma, profiller, kaynaklar, rehber,
/// ebeveyn denetimi, depolama ve hakkında.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _version = '';
  bool _resyncing = false;
  bool _refreshingGuide = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadVersion());
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (_) {
      // Sürüm okunamazsa satır sürümsüz görünür.
    }
  }

  Future<void> _resyncAll() async {
    if (_resyncing) return;
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final l = AppLocalizations.of(context);
    final sources = await ref
        .read(databaseProvider)
        .sourceDao
        .getByProfile(profileId);
    if (!mounted) return;
    if (sources.isEmpty) {
      showHStreamSnack(context, l.noSourcesMessageShort);
      return;
    }
    setState(() => _resyncing = true);
    final sync = ref.read(syncServiceProvider);
    var ok = 0;
    for (final source in sources) {
      try {
        await sync.resync(source.id);
        ok++;
      } catch (_) {
        // Hata olsa da diğer kaynaklar yenilenir.
      }
    }
    if (!mounted) return;
    setState(() => _resyncing = false);
    showHStreamSnack(
      context,
      ok == sources.length ? l.resyncAllDone : l.errorGeneric,
    );
  }

  Future<void> _refreshAllGuides() async {
    if (_refreshingGuide) return;
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final l = AppLocalizations.of(context);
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
    setState(() => _refreshingGuide = true);
    final sync = ref.read(syncServiceProvider);
    var total = 0;
    var ok = 0;
    for (final source in eligible) {
      try {
        total += await sync.refreshEpg(source.id);
        ok++;
      } catch (_) {
        // Tek kaynak hatası akışı durdurmaz.
      }
    }
    if (!mounted) return;
    setState(() => _refreshingGuide = false);
    showHStreamSnack(
      context,
      ok > 0 ? l.guideRefreshed(total) : l.guideRefreshFailed,
    );
  }

  Future<void> _clearHistory() async {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final l = AppLocalizations.of(context);
    final ok = await showHStreamConfirmDialog(
      context,
      title: l.clearHistoryConfirm,
      message: l.clearHistoryConfirmMessage,
      confirmLabel: l.clearHistory,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(catalogRepositoryProvider).clearHistory(profileId);
    if (!mounted) return;
    showHStreamSnack(context, l.clearHistoryDone);
  }

  Future<void> _switchProfile(Profile profile) async {
    final activeId = ref.read(activeProfileIdProvider);
    if (activeId == profile.id) return;
    final l = AppLocalizations.of(context);
    await ref.read(activeProfileIdProvider.notifier).select(profile.id);
    ref.read(parentalUnlockedProvider.notifier).relock();
    if (!mounted) return;
    showHStreamSnack(context, l.profileSwitched(profile.name));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final profileId = ref.watch(activeProfileIdProvider);
    final profiles = ref.watch(profilesProvider).value ?? const <Profile>[];
    final activeProfile = ref.watch(activeProfileProvider);
    final hasPin = ref.watch(hasPinProvider);
    final player = settings.player;
    final systemLanguage = WidgetsBinding
        .instance
        .platformDispatcher
        .locale
        .languageCode;
    final deviceLanguageName = systemLanguage == 'tr'
        ? l.languageTurkish
        : l.languageEnglish;
    String themeLabel(AppThemeMode mode) => switch (mode) {
      AppThemeMode.system => l.themeSystem,
      AppThemeMode.dark => l.themeDark,
      AppThemeMode.light => l.themeLight,
      AppThemeMode.darkRed => l.themeDarkRed,
      AppThemeMode.darkNavy => l.themeDarkNavy,
      AppThemeMode.darkEmerald => l.themeDarkEmerald,
    };
    String themeDesc(AppThemeMode mode) => switch (mode) {
      AppThemeMode.system => l.themeSystemDesc,
      AppThemeMode.dark => l.themeDarkDesc,
      AppThemeMode.light => l.themeLightDesc,
      AppThemeMode.darkRed => l.themeDarkRedDesc,
      AppThemeMode.darkNavy => l.themeDarkNavyDesc,
      AppThemeMode.darkEmerald => l.themeDarkEmeraldDesc,
    };
    IconData themeIcon(AppThemeMode mode) => switch (mode) {
      AppThemeMode.system => Icons.brightness_auto_outlined,
      AppThemeMode.light => Icons.light_mode_outlined,
      AppThemeMode.darkRed => Icons.wine_bar_outlined,
      AppThemeMode.darkNavy => Icons.water_outlined,
      AppThemeMode.darkEmerald => Icons.diamond_outlined,
      AppThemeMode.dark => Icons.dark_mode_outlined,
    };
    final languageLabel = settings.localeCode == 'tr'
        ? l.languageTurkish
        : settings.localeCode == 'en'
        ? l.languageEnglish
        : '${l.languageDevice} · $deviceLanguageName';
    String speedLabel(double speed) {
      final text = speed == speed.roundToDouble()
          ? speed.toStringAsFixed(0)
          : speed.toString();
      return '$text×';
    }
    String audioDelayLabel(int ms) {
      if (ms == 0) return '0 ms';
      return ms > 0 ? '+$ms ms' : '$ms ms';
    }

    String bufferLabel(BufferMode mode) => switch (mode) {
      BufferMode.lowLatency => l.bufferLowLatency,
      BufferMode.balanced => l.bufferBalanced,
      BufferMode.highStability => l.bufferHighStability,
    };
    String bufferDesc(BufferMode mode) => switch (mode) {
      BufferMode.lowLatency => l.bufferLowLatencyDesc,
      BufferMode.balanced => l.bufferBalancedDesc,
      BufferMode.highStability => l.bufferHighStabilityDesc,
    };
    IconData bufferIcon(BufferMode mode) => switch (mode) {
      BufferMode.lowLatency => Icons.bolt_outlined,
      BufferMode.balanced => Icons.balance,
      BufferMode.highStability => Icons.shield_outlined,
    };
    String aspectLabel(AspectMode mode) => switch (mode) {
      AspectMode.contain => l.aspectContain,
      AspectMode.cover => l.aspectCover,
      AspectMode.ratio16x9 => l.aspect16x9,
      AspectMode.ratio4x3 => l.aspect4x3,
    };
    IconData aspectIcon(AspectMode mode) => switch (mode) {
      AspectMode.contain => Icons.fit_screen_outlined,
      AspectMode.cover => Icons.fullscreen,
      AspectMode.ratio16x9 => Icons.crop_16_9,
      AspectMode.ratio4x3 => Icons.crop_landscape,
    };
    String quickAccessLabel(QuickAccessItem item) => switch (item) {
      QuickAccessItem.guide => l.navGuide,
      QuickAccessItem.search => l.navSearch,
      QuickAccessItem.downloads => l.downloads,
      QuickAccessItem.live => l.navLive,
      QuickAccessItem.movies => l.navMovies,
      QuickAccessItem.series => l.navSeries,
    };
    IconData quickAccessIcon(QuickAccessItem item) => switch (item) {
      QuickAccessItem.guide => Icons.calendar_view_week_outlined,
      QuickAccessItem.search => Icons.search,
      QuickAccessItem.downloads => Icons.download_outlined,
      QuickAccessItem.live => Icons.live_tv_outlined,
      QuickAccessItem.movies => Icons.movie_outlined,
      QuickAccessItem.series => Icons.video_library_outlined,
    };

    return ColoredBox(
      color: c.background,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: HStreamPageHeader(title: l.settingsTitle),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SettingsSection(
                        title: l.appearance,
                        icon: Icons.palette_outlined,
                        children: [
                          SettingsMenuTile<AppThemeMode>(
                            icon: Icons.contrast,
                            title: l.theme,
                            valueLabel: themeLabel(settings.themeMode),
                            subtitle: themeDesc(settings.themeMode),
                            options: [
                              for (final mode in AppThemeMode.values)
                                (
                                  value: mode,
                                  icon: themeIcon(mode),
                                  label: themeLabel(mode),
                                  subtitle: themeDesc(mode),
                                ),
                            ],
                            selected: settings.themeMode,
                            onSelected: (mode) {
                              HStreamHaptics.medium();
                              unawaited(controller.setThemeMode(mode));
                            },
                          ),
                          SettingsMenuTile<String>(
                            icon: Icons.translate,
                            title: l.language,
                            valueLabel: languageLabel,
                            options: [
                              (
                                value: '',
                                icon: Icons.phone_android_outlined,
                                label: l.languageDevice,
                                subtitle: deviceLanguageName,
                              ),
                              (
                                value: 'tr',
                                icon: Icons.language,
                                label: l.languageTurkish,
                                subtitle: null,
                              ),
                              (
                                value: 'en',
                                icon: Icons.language,
                                label: l.languageEnglish,
                                subtitle: null,
                              ),
                            ],
                            selected: settings.localeCode,
                            onSelected: (code) =>
                                unawaited(controller.setLocaleCode(code)),
                          ),
                          SettingsSwitchTile(
                            icon: Icons.vibration,
                            title: l.hapticFeedback,
                            subtitle: l.hapticFeedbackDesc,
                            value: settings.hapticsEnabled,
                            onChanged: (value) => unawaited(
                              controller.setHapticsEnabled(value),
                            ),
                          ),
                          SettingsSwitchTile(
                            icon: Icons.animation,
                            title: l.animations,
                            subtitle: l.animationsDesc,
                            value: settings.animationsEnabled,
                            onChanged: (value) => unawaited(
                              controller.setAnimationsEnabled(value),
                            ),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.quickAccess,
                        icon: Icons.bolt_outlined,
                        children: [
                          SettingsMultiMenuTile<QuickAccessItem>(
                            icon: Icons.dashboard_customize_outlined,
                            title: l.quickAccess,
                            subtitle: l.quickAccessDesc,
                            valueLabel: l.quickAccessSelected(
                              settings.quickAccess.length,
                              QuickAccessItem.values.length,
                            ),
                            options: [
                              for (final item in QuickAccessItem.values)
                                (
                                  value: item,
                                  icon: quickAccessIcon(item),
                                  label: quickAccessLabel(item),
                                  subtitle: null,
                                ),
                            ],
                            selected: settings.quickAccess.toSet(),
                            onChanged: (items) => unawaited(
                              controller.setQuickAccessItems([
                                for (final item in QuickAccessItem.values)
                                  if (items.contains(item)) item,
                              ]),
                            ),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.playback,
                        icon: Icons.play_circle_outline,
                        children: [
                          SettingsMenuTile<bool>(
                            icon: Icons.memory,
                            title: l.hardwareDecoding,
                            subtitle: l.hardwareDecodingDesc,
                            valueLabel: player.hardwareDecoding
                                ? l.hwAuto
                                : l.hwSoftware,
                            options: [
                              (
                                value: true,
                                icon: Icons.auto_awesome_outlined,
                                label: l.hwAuto,
                                subtitle: null,
                              ),
                              (
                                value: false,
                                icon: Icons.code,
                                label: l.hwSoftware,
                                subtitle: null,
                              ),
                            ],
                            selected: player.hardwareDecoding,
                            onSelected: (value) => unawaited(
                              controller.updatePlayerSettings(
                                player.copyWith(hardwareDecoding: value),
                              ),
                            ),
                          ),
                          SettingsMenuTile<BufferMode>(
                            icon: Icons.speed,
                            title: l.bufferSettings,
                            subtitle: bufferDesc(player.bufferMode),
                            valueLabel: bufferLabel(player.bufferMode),
                            options: [
                              for (final mode in BufferMode.values)
                                (
                                  value: mode,
                                  icon: bufferIcon(mode),
                                  label: bufferLabel(mode),
                                  subtitle: bufferDesc(mode),
                                ),
                            ],
                            selected: player.bufferMode,
                            onSelected: (value) => unawaited(
                              controller.updatePlayerSettings(
                                player.copyWith(bufferMode: value),
                              ),
                            ),
                          ),
                          SettingsSwitchTile(
                            icon: Icons.skip_next_outlined,
                            title: l.autoPlayNext,
                            subtitle: l.autoPlayNextDesc,
                            value: player.autoPlayNext,
                            onChanged: (value) => unawaited(
                              controller.updatePlayerSettings(
                                player.copyWith(autoPlayNext: value),
                              ),
                            ),
                          ),
                          SettingsMenuTile<double>(
                            icon: Icons.fast_forward_outlined,
                            title: l.defaultSpeed,
                            valueLabel: speedLabel(player.defaultSpeed),
                            options: const [
                              (
                                value: 0.5,
                                icon: Icons.slow_motion_video,
                                label: '0.5×',
                                subtitle: null,
                              ),
                              (
                                value: 0.75,
                                icon: Icons.slow_motion_video,
                                label: '0.75×',
                                subtitle: null,
                              ),
                              (
                                value: 1.0,
                                icon: Icons.speed,
                                label: '1×',
                                subtitle: null,
                              ),
                              (
                                value: 1.25,
                                icon: Icons.fast_forward,
                                label: '1.25×',
                                subtitle: null,
                              ),
                              (
                                value: 1.5,
                                icon: Icons.fast_forward,
                                label: '1.5×',
                                subtitle: null,
                              ),
                              (
                                value: 2.0,
                                icon: Icons.fast_forward,
                                label: '2×',
                                subtitle: null,
                              ),
                            ],
                            selected: player.defaultSpeed,
                            onSelected: (value) => unawaited(
                              controller.updatePlayerSettings(
                                player.copyWith(defaultSpeed: value),
                              ),
                            ),
                          ),
                          SettingsMenuTile<int>(
                            icon: Icons.sync_alt,
                            title: l.audioDelay,
                            subtitle: l.audioDelayDesc,
                            valueLabel: audioDelayLabel(player.audioDelayMs),
                            options: [
                              for (final ms in const [
                                -500,
                                -250,
                                -100,
                                -50,
                                0,
                                50,
                                100,
                                250,
                                500,
                              ])
                                (
                                  value: ms,
                                  icon: ms == 0
                                      ? Icons.sync
                                      : ms < 0
                                      ? Icons.fast_rewind_outlined
                                      : Icons.fast_forward_outlined,
                                  label: audioDelayLabel(ms),
                                  subtitle: null,
                                ),
                            ],
                            selected: player.audioDelayMs,
                            onSelected: (value) => unawaited(
                              controller.updatePlayerSettings(
                                player.copyWith(audioDelayMs: value),
                              ),
                            ),
                          ),
                          SettingsMenuTile<AspectMode>(
                            icon: Icons.aspect_ratio,
                            title: l.defaultAspect,
                            valueLabel: aspectLabel(player.aspectMode),
                            options: [
                              for (final mode in AspectMode.values)
                                (
                                  value: mode,
                                  icon: aspectIcon(mode),
                                  label: aspectLabel(mode),
                                  subtitle: null,
                                ),
                            ],
                            selected: player.aspectMode,
                            onSelected: (value) => unawaited(
                              controller.updatePlayerSettings(
                                player.copyWith(aspectMode: value),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.profilesSection,
                        icon: Icons.group_outlined,
                        children: [
                          if (profiles.isNotEmpty)
                            SettingsMenuTile<int>(
                              icon: Icons.person_outline,
                              title: l.activeProfile,
                              valueLabel: activeProfile?.name ?? l.activeProfile,
                              options: [
                                for (final profile in profiles)
                                  (
                                    value: profile.id,
                                    icon: profile.id == activeProfile?.id
                                        ? Icons.person
                                        : Icons.person_outline,
                                    label: profile.name,
                                    subtitle: null,
                                  ),
                              ],
                              selected: activeProfile?.id ?? -1,
                              onSelected: (id) {
                                final profile = profiles
                                    .where((p) => p.id == id)
                                    .firstOrNull;
                                if (profile != null) {
                                  unawaited(_switchProfile(profile));
                                }
                              },
                            ),
                          SettingsNavTile(
                            icon: Icons.manage_accounts_outlined,
                            title: l.manageProfiles,
                            subtitle: l.profilesDesc,
                            onTap: () => unawaited(
                              context.push('/settings/profiles'),
                            ),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.sourcesSection,
                        icon: Icons.playlist_play,
                        children: [
                          SettingsNavTile(
                            icon: Icons.playlist_play,
                            title: l.manageSources,
                            subtitle: l.sourcesDesc,
                            onTap: () => unawaited(
                              context.push('/settings/sources'),
                            ),
                          ),
                          SettingsNavTile(
                            icon: Icons.add,
                            title: l.addSource,
                            onTap: () => unawaited(
                              context.push('/settings/sources/add'),
                            ),
                          ),
                          SettingsActionTile(
                            icon: Icons.sync,
                            title: _resyncing ? l.syncRunning : l.resyncAll,
                            busy: _resyncing,
                            onTap: _resyncing
                                ? null
                                : () => unawaited(_resyncAll()),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.guideSection,
                        icon: Icons.calendar_view_week_outlined,
                        children: [
                          SettingsActionTile(
                            icon: Icons.calendar_view_week_outlined,
                            title: _refreshingGuide
                                ? l.guideRefreshing
                                : l.refreshAllGuides,
                            subtitle: l.guideSectionDesc,
                            busy: _refreshingGuide,
                            onTap: _refreshingGuide
                                ? null
                                : () => unawaited(_refreshAllGuides()),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.parentalSection,
                        icon: Icons.lock_outline,
                        children: [
                          SettingsNavTile(
                            icon: Icons.lock_outline,
                            title: l.manageParental,
                            subtitle: hasPin
                                ? '${l.parentalDesc} · ${l.active}'
                                : l.parentalDesc,
                            onTap: () => unawaited(
                              context.push('/settings/parental'),
                            ),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.storageSection,
                        icon: Icons.folder_outlined,
                        children: [
                          SettingsNavTile(
                            icon: Icons.download_outlined,
                            title: l.downloads,
                            onTap: () => unawaited(context.push('/downloads')),
                          ),
                          SettingsActionTile(
                            icon: Icons.history,
                            title: l.clearHistory,
                            subtitle: l.clearHistoryDesc,
                            onTap: profileId == null
                                ? null
                                : () => unawaited(_clearHistory()),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.aboutSection,
                        icon: Icons.info_outline,
                        children: [
                          SettingsNavTile(
                            icon: Icons.info_outline,
                            title: l.aboutSection,
                            subtitle: _version.isEmpty
                                ? null
                                : l.versionLabel(_version),
                            onTap: () => unawaited(
                              context.push('/settings/about'),
                            ),
                          ),
                          SettingsNavTile(
                            icon: Icons.description_outlined,
                            title: l.licenses,
                            onTap: () => showLicensePage(
                              context: context,
                              applicationName: 'HStream',
                              applicationVersion: _version,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
