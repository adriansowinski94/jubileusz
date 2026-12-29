import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/media_names.dart';
import 'sound_player.dart';

/// Przerwa na tym ekranie: godzina końca albo null, gdy gracie.
class BreakController extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void start(Duration duration) {
    state = DateTime.now().add(duration);
    final sound = ref.read(soundPlayerProvider)..duck(true);
    unawaited(sound.effect(Sfx.halftime));
  }

  /// Przedłuża od teraz, jeśli czas już minął.
  void extend(Duration duration) {
    final now = DateTime.now();
    final end = state;
    state = (end == null || end.isBefore(now) ? now : end).add(duration);
  }

  void stop() {
    if (state == null) return;
    state = null;
    ref.read(soundPlayerProvider).duck(false);
  }
}

final breakProvider = NotifierProvider<BreakController, DateTime?>(
  BreakController.new,
);
