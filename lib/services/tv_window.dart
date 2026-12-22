import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Okno Windows na pełnym ekranie i bez usypiania ekranu.
/// Druga strona kanału: `windows/runner/flutter_window.cpp`.
class TvWindow {
  const TvWindow._();

  static const _channel = MethodChannel('jubileusz/window');

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static Future<void> setTvMode(bool enabled) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('setTvMode', enabled);
    } on MissingPluginException {
      // Starsze okno bez tego kanału: zostaje zwykły rozmiar.
    }
  }
}
