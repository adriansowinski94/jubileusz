import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config.dart';
import '../state/settings_provider.dart';
import '../state/theme_providers.dart';
import '../widgets/show/show_overlay.dart';
import 'router.dart';
import 'theme.dart';

class JubileuszApp extends ConsumerWidget {
  const JubileuszApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = ref.watch(accentColorProvider);
    final router = ref.watch(routerProvider);
    final tv = ref.watch(tvModeProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(accent),
      themeAnimationDuration: const Duration(milliseconds: 600),
      routerConfig: router,
      builder: (context, child) {
        final page = child ?? const SizedBox.shrink();
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // Z kanapy czyta się gorzej niż przy biurku.
            textScaler: tv ? const TextScaler.linear(1.25) : null,
          ),
          child: ShowOverlay(child: page),
        );
      },
    );
  }
}
