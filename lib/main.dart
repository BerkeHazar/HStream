import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/providers.dart';

/// Uygulama girişi: çekirdeği başlatır, sağlayıcıları hazırlar ve arayüzü açar.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
