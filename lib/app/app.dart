import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/platform/hstream_haptics.dart';
import '../core/platform/tv_detection.dart';
import '../features/downloads/presentation/downloads_providers.dart';
import '../core/theme/hstream_theme.dart';
import '../l10n/gen/app_localizations.dart';
import 'app_preferences.dart';
import 'providers.dart';
import 'router.dart';

/// HStream kök widget'ı: tema, dil, yönlendirici.
///
/// Açılış logosu Android başlatma ekranından gelir; uygulama ilk karesini
/// çizince doğrudan ana ekran açılır.
class HStreamApp extends ConsumerStatefulWidget {
  const HStreamApp({super.key});

  @override
  ConsumerState<HStreamApp> createState() => _HStreamAppState();
}

class _HStreamAppState extends ConsumerState<HStreamApp> {
  @override
  void initState() {
    super.initState();
    // İndirme hizmetini açılışta hazırla: yarıda kalan indirmeler uygulama
    // açılır açılmaz kaldığı yerden sürer, arka plan hizmeti devreye girer.
    ref.read(downloadServiceProvider);
    unawaited(
      detectTelevision().then((value) {
        if (value && mounted) {
          ref.read(isTvDeviceProvider.notifier).setTv(true);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final router = ref.watch(routerProvider);
    // Dokunsal geri bildirim ayarı tüm dokunuşlardan önce uygulanır.
    HStreamHaptics.enabled = settings.hapticsEnabled;
    // Açık seçimli koyu paletler kendi paletlerini darkTheme olarak kullanır.
    final palette = HStreamTheme.paletteFor(settings.themeMode);
    final themeMode = switch (settings.themeMode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      _ => ThemeMode.dark,
    };
    final locale = settings.localeCode.isEmpty
        ? null
        : Locale(settings.localeCode);

    final animations = settings.animationsEnabled;

    return MaterialApp.router(
      title: 'HStream',
      debugShowCheckedModeBanner: false,
      theme: HStreamTheme.light,
      darkTheme: palette ?? HStreamTheme.dark,
      themeMode: themeMode,
      // Tema değişimi anında uygulanır. Renkleri kare kare karıştırmak tüm
      // ekranı her karede yeniden çizdirip takılmaya yol açıyordu.
      themeAnimationDuration: Duration.zero,

      // Ayarlardan animasyonlar kapatılınca tüm geçişler ve hareketler durur.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            disableAnimations: !animations || media.disableAnimations,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      // Açık seçim yoksa cihaz dili Türkçeyse Türkçe, değilse İngilizce açılır.
      localeListResolutionCallback: (locales, supportedLocales) {
        for (final deviceLocale in locales ?? const <Locale>[]) {
          if (deviceLocale.languageCode == 'tr') return const Locale('tr');
          if (deviceLocale.languageCode == 'en') return const Locale('en');
        }
        return const Locale('en');
      },
      routerConfig: router,
    );
  }
}

/// Yönlendirici sağlayıcısı. Ön kurulum tamamlanmadıysa ilk açılış ekranı
/// gösterilir; tüm ekranlar bu yönlendirici üzerinden açılır.
final routerProvider = Provider<GoRouter>((ref) {
  final router = createHStreamRouter(ref);
  ref.onDispose(router.dispose);
  return router;
});
