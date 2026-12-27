import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/providers.dart';

/// Uygulama girişi: çekirdeği başlatır, sağlayıcıları hazırlar ve arayüzü açar.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Yakalanmamış hata uygulamayı sessizce kapatmasın; çerçeve hatası
  // günlüğe düşer, uygulama açık kalır.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  // Beklenmedik asenkron Dart hataları da süreci sonlandırmasın.
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('HStream hata: $error');
    return true;
  };
  final core = await bootstrapCore();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(core.sharedPreferences),
        databaseProvider.overrideWithValue(core.database),
      ],
      child: const HStreamApp(),
    ),
  );
}
