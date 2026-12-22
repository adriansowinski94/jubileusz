import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/settings_store.dart';
import '../services/tv_window.dart';

/// Podmieniany w `main()` na wczytane ustawienia.
final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => const SettingsStore(null),
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(settingsStoreProvider).read();

  void change(AppSettings settings) {
    state = settings;
    unawaited(ref.read(settingsStoreProvider).write(settings));
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// Tryb TV: pełny ekran, większe napisy, ekran nie gaśnie (F11).
class TvModeController extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() {
    state = !state;
    unawaited(TvWindow.setTvMode(state));
  }
}

final tvModeProvider = NotifierProvider<TvModeController, bool>(
  TvModeController.new,
);
