import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'show_steps.dart';

/// Kolejka widowiska: pierwszy element jest na ekranie.
class ShowController extends Notifier<List<ShowStep>> {
  final Set<String> _introsPlayed = {};

  @override
  List<ShowStep> build() => const [];

  void add(List<ShowStep> steps) {
    if (steps.isNotEmpty) state = [...state, ...steps];
  }

  /// Zamyka [step]. Drugie wywołanie dla tego samego nic nie robi.
  void finish(ShowStep step) {
    if (state.isNotEmpty && identical(state.first, step)) {
      state = state.sublist(1);
    }
  }

  /// Intro gry rusza samo tylko raz od uruchomienia apki.
  void autoIntro(String gameId, String path) {
    if (_introsPlayed.add(gameId)) add([VideoStep(path)]);
  }
}

final showProvider = NotifierProvider<ShowController, List<ShowStep>>(
  ShowController.new,
);
