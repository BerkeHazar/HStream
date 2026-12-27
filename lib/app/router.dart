import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/hstream_common.dart';
import '../features/catalog/presentation/movies_screen.dart';
import '../features/catalog/presentation/search_screen.dart';
import '../features/catalog/presentation/series_detail_screen.dart';
import '../features/catalog/presentation/series_screen.dart';
import '../features/epg/presentation/guide_screen.dart';
import '../features/downloads/presentation/downloads_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/live/presentation/live_screen.dart';
import '../features/onboarding/presentation/source_wizard_screen.dart';
import '../features/player/presentation/player_screen.dart';
import '../features/player/presentation/playback_launcher.dart';
import '../features/settings/presentation/about_screen.dart';
import '../features/settings/presentation/parental_screen.dart';
import '../features/settings/presentation/profiles_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/source_edit_screen.dart';
import '../features/settings/presentation/sources_screen.dart';
import '../l10n/gen/app_localizations.dart';
import 'app_shell.dart';
import 'providers.dart';

/// Kabuktaki sekme sırası. Hem alt menü hem yan menü bu sırayı kullanır.
class HStreamTabs {
  const HStreamTabs._();

  static const int home = 0;
  static const int live = 1;
  static const int movies = 2;
  static const int series = 3;
  static const int guide = 4;
  static const int search = 5;
  static const int settings = 6;
}

/// Uygulama yönlendiricisini oluşturur.
///
/// İlk kurulum tamamlanmadıysa `/welcome`, tamamlandıysa `/home` açılır.
GoRouter createHStreamRouter(Ref ref) {
  final prefs = ref.read(appPreferencesProvider);
  final initialLocation = prefs.onboardingDone ? '/home' : '/welcome';

  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) {
      final done = ref.read(appPreferencesProvider).onboardingDone;
      final atWelcome = state.matchedLocation == '/welcome';
      if (!done && !atWelcome) return '/welcome';
      if (done && atWelcome) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const SourceWizardScreen(onboarding: true),
      ),
      GoRoute(
        path: '/player',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is PlayerLaunch) return PlayerScreen(launch: extra);
          return _RouteMessage(
            icon: Symbols.play_disabled_rounded,
            message: (l) => l.noStreamUrl,
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/live',
                builder: (context, state) => const LiveScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/movies',
                builder: (context, state) => const MoviesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/series',
                builder: (context, state) => const SeriesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/epg',
                builder: (context, state) => const GuideScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/downloads',
        builder: (context, state) => const DownloadsScreen(),
      ),
      GoRoute(
        path: '/series/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _RouteMessage(
              icon: Symbols.video_library_rounded,
              message: (l) => l.errorEmpty,
            );
          }
          return SeriesDetailScreen(seriesId: id);
        },
      ),
      GoRoute(
        path: '/settings/sources',
        builder: (context, state) => const SourcesScreen(),
      ),
      GoRoute(
        path: '/settings/sources/add',
        builder: (context, state) =>
            const SourceWizardScreen(onboarding: false),
      ),
      GoRoute(
        path: '/settings/sources/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _RouteMessage(
              icon: Symbols.playlist_remove_rounded,
              message: (l) => l.errorGeneric,
            );
          }
          return SourceEditScreen(sourceId: id);
        },
      ),
      GoRoute(
        path: '/settings/profiles',
        builder: (context, state) => const ProfilesScreen(),
      ),
      GoRoute(
        path: '/settings/parental',
        builder: (context, state) => const ParentalScreen(),
      ),
      GoRoute(
        path: '/settings/about',
        builder: (context, state) => const AboutScreen(),
      ),
    ],
    errorBuilder: (context, state) => _RouteMessage(
      icon: Symbols.error_rounded,
      message: (l) => l.errorGeneric,
    ),
  );
}

/// Geçersiz rota için sade hata ekranı.
class _RouteMessage extends StatelessWidget {
  const _RouteMessage({required this.icon, required this.message});

  final IconData icon;
  final String Function(AppLocalizations) message;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: HStreamEmptyState(icon: icon, title: message(l), message: ''),
    );
  }
}
