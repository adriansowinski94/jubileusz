import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/config_error_app.dart';
import 'core/config.dart';
import 'services/settings_store.dart';
import 'state/settings_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.isConfigured) {
    runApp(const ConfigErrorApp());
    return;
  }

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseKey,
  );

  final settings = await SettingsStore.load();

  runApp(
    ProviderScope(
      retry: _noRetry,
      overrides: [settingsStoreProvider.overrideWithValue(settings)],
      child: const JubileuszApp(),
    ),
  );
}

/// Bez automatycznych ponowień Riverpoda – błąd od razu pokazujemy
/// razem z przyciskiem „Spróbuj ponownie”.
Duration? _noRetry(int retryCount, Object error) => null;
