import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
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
    final systemLanguage =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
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
      AppThemeMode.system => Symbols.brightness_auto_rounded,
      AppThemeMode.light => Symbols.light_mode_rounded,
      AppThemeMode.darkRed => Symbols.wine_bar_rounded,
      AppThemeMode.darkNavy => Symbols.water_rounded,
      AppThemeMode.darkEmerald => Symbols.diamond_rounded,
      AppThemeMode.dark => Symbols.dark_mode_rounded,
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
      BufferMode.lowLatency => Symbols.bolt_rounded,
      BufferMode.balanced => Symbols.balance_rounded,
      BufferMode.highStability => Symbols.shield_rounded,
    };
    String aspectLabel(AspectMode mode) => switch (mode) {
      AspectMode.contain => l.aspectContain,
      AspectMode.cover => l.aspectCover,
      AspectMode.ratio16x9 => l.aspect16x9,
      AspectMode.ratio4x3 => l.aspect4x3,
    };
    IconData aspectIcon(AspectMode mode) => switch (mode) {
      AspectMode.contain => Symbols.fit_screen_rounded,
      AspectMode.cover => Symbols.fullscreen_rounded,
      AspectMode.ratio16x9 => Symbols.crop_16_9_rounded,
      AspectMode.ratio4x3 => Symbols.crop_landscape_rounded,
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
      QuickAccessItem.guide => Symbols.calendar_view_week_rounded,
      QuickAccessItem.search => Symbols.search_rounded,
      QuickAccessItem.downloads => Symbols.download_rounded,
      QuickAccessItem.live => Symbols.live_tv_rounded,
      QuickAccessItem.movies => Symbols.movie_rounded,
      QuickAccessItem.series => Symbols.video_library_rounded,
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
                        children: [
                          SettingsMenuTile<AppThemeMode>(
                            icon: Symbols.contrast_rounded,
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
                            icon: Symbols.translate_rounded,
                            title: l.language,
                            valueLabel: languageLabel,
                            options: [
                              (
                                value: '',
                                icon: Symbols.phone_android_rounded,
                                label: l.languageDevice,
                                subtitle: deviceLanguageName,
                              ),
                              (
                                value: 'tr',
                                icon: Symbols.language_rounded,
                                label: l.languageTurkish,
                                subtitle: null,
                              ),
                              (
                                value: 'en',
                                icon: Symbols.language_rounded,
                                label: l.languageEnglish,
                                subtitle: null,
                              ),
                            ],
                            selected: settings.localeCode,
                            onSelected: (code) =>
                                unawaited(controller.setLocaleCode(code)),
                          ),
                          SettingsSwitchTile(
                            icon: Symbols.vibration_rounded,
                            title: l.hapticFeedback,
                            subtitle: l.hapticFeedbackDesc,
                            value: settings.hapticsEnabled,
                            onChanged: (value) =>
                                unawaited(controller.setHapticsEnabled(value)),
                          ),
                          SettingsSwitchTile(
                            icon: Symbols.animation_rounded,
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
                        children: [
                          SettingsMultiMenuTile<QuickAccessItem>(
                            icon: Symbols.dashboard_customize_rounded,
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
                        children: [
                          SettingsMenuTile<bool>(
                            icon: Symbols.memory_rounded,
                            title: l.hardwareDecoding,
                            subtitle: l.hardwareDecodingDesc,
                            valueLabel: player.hardwareDecoding
                                ? l.hwAuto
                                : l.hwSoftware,
                            options: [
                              (
                                value: true,
                                icon: Symbols.auto_awesome_rounded,
                                label: l.hwAuto,
                                subtitle: null,
                              ),
                              (
                                value: false,
                                icon: Symbols.code_rounded,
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
                            icon: Symbols.speed_rounded,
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
                            icon: Symbols.skip_next_rounded,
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
                            icon: Symbols.fast_forward_rounded,
                            title: l.defaultSpeed,
                            valueLabel: speedLabel(player.defaultSpeed),
                            options: const [
                              (
                                value: 0.5,
                                icon: Symbols.slow_motion_video_rounded,
                                label: '0.5×',
                                subtitle: null,
                              ),
                              (
                                value: 0.75,
                                icon: Symbols.slow_motion_video_rounded,
                                label: '0.75×',
                                subtitle: null,
                              ),
                              (
                                value: 1.0,
                                icon: Symbols.speed_rounded,
                                label: '1×',
                                subtitle: null,
                              ),
                              (
                                value: 1.25,
                                icon: Symbols.fast_forward_rounded,
                                label: '1.25×',
                                subtitle: null,
                              ),
                              (
                                value: 1.5,
                                icon: Symbols.fast_forward_rounded,
                                label: '1.5×',
                                subtitle: null,
                              ),
                              (
                                value: 2.0,
                                icon: Symbols.fast_forward_rounded,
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
                            icon: Symbols.sync_alt_rounded,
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
                                      ? Symbols.sync_rounded
                                      : ms < 0
                                      ? Symbols.fast_rewind_rounded
                                      : Symbols.fast_forward_rounded,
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
                            icon: Symbols.aspect_ratio_rounded,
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
                        children: [
                          if (profiles.isNotEmpty)
                            SettingsMenuTile<int>(
                              icon: Symbols.person_rounded,
                              title: l.activeProfile,
                              valueLabel:
                                  activeProfile?.name ?? l.activeProfile,
                              options: [
                                for (final profile in profiles)
                                  (
                                    value: profile.id,
                                    icon: Symbols.person_rounded,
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
                            icon: Symbols.manage_accounts_rounded,
                            title: l.manageProfiles,
                            subtitle: l.profilesDesc,
                            onTap: () =>
                                unawaited(context.push('/settings/profiles')),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.sourcesSection,
                        children: [
                          SettingsNavTile(
                            icon: Symbols.playlist_play_rounded,
                            title: l.manageSources,
                            subtitle: l.sourcesDesc,
                            onTap: () =>
                                unawaited(context.push('/settings/sources')),
                          ),
                          SettingsNavTile(
                            icon: Symbols.add_rounded,
                            title: l.addSource,
                            onTap: () => unawaited(
                              context.push('/settings/sources/add'),
                            ),
                          ),
                          SettingsActionTile(
                            icon: Symbols.sync_rounded,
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
                        children: [
                          SettingsActionTile(
                            icon: Symbols.calendar_view_week_rounded,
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
                        children: [
                          SettingsNavTile(
                            icon: Symbols.lock_rounded,
                            title: l.manageParental,
                            subtitle: hasPin
                                ? '${l.parentalDesc} · ${l.active}'
                                : l.parentalDesc,
                            onTap: () =>
                                unawaited(context.push('/settings/parental')),
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l.storageSection,
                        children: [
                          SettingsNavTile(
                            icon: Symbols.download_rounded,
                            title: l.downloads,
                            onTap: () => unawaited(context.push('/downloads')),
                          ),
                          SettingsActionTile(
                            icon: Symbols.history_rounded,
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
                        children: [
                          SettingsNavTile(
                            icon: Symbols.info_rounded,
                            title: l.aboutSection,
                            subtitle: _version.isEmpty
                                ? null
                                : l.versionLabel(_version),
                            onTap: () =>
                                unawaited(context.push('/settings/about')),
                          ),
                          SettingsNavTile(
                            icon: Symbols.description_rounded,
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
