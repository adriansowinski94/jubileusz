import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../data/tournament_repository.dart';
import '../../domain/media_names.dart';
import '../../services/tv_window.dart';
import '../../state/break_controller.dart';
import '../../state/card_table.dart';
import '../../state/media_provider.dart';
import '../../state/pilot_host.dart';
import '../../state/settings_provider.dart';
import '../../state/show_controller.dart';
import '../../state/show_steps.dart';
import '../../state/sound_player.dart';
import '../../state/tournament_controller.dart';
import 'break_view.dart';
import 'card_view.dart';
import 'result_view.dart';
import 'video_view.dart';

/// Leży nad całą apką: obserwuje turniej i puszcza widowisko (wyniki,
/// karty, półmetek, filmy, mistrz). Obsługuje też klawisze: F11, Esc
/// i soundboard (1–0, P stop, M podkład).
class ShowOverlay extends ConsumerStatefulWidget {
  const ShowOverlay({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ShowOverlay> createState() => _ShowOverlayState();
}

class _ShowOverlayState extends ConsumerState<ShowOverlay> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (event.logicalKey == LogicalKeyboardKey.f11 && TvWindow.supported) {
      ref.read(tvModeProvider.notifier).toggle();
      return true;
    }
    final queue = ref.read(showProvider);
    if (event.logicalKey == LogicalKeyboardKey.escape && queue.isNotEmpty) {
      ref.read(showProvider.notifier).finish(queue.first);
      return true;
    }
    return _onSoundKey(event.logicalKey);
  }

  static final _digits = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
    LogicalKeyboardKey.digit0,
  ];

  bool _onSoundKey(LogicalKeyboardKey key) {
    final library = ref.read(mediaLibraryProvider).value;
    final keyboard = HardwareKeyboard.instance;
    if (library == null ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return false;
    }
    // Podczas pisania cyfry i litery należą do pola tekstowego.
    final typing =
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<EditableText>() !=
        null;
    if (typing) return false;
    final sound = ref.read(soundPlayerProvider);
    if (key == LogicalKeyboardKey.keyP) {
      sound.stopEffect();
      return true;
    }
    if (key == LogicalKeyboardKey.keyM) {
      sound.toggleMute();
      return true;
    }
    final files = [
      for (final (_, file) in soundboardSounds)
        if (library.path(file) != null) file,
    ];
    final index = _digits.indexOf(key);
    if (index < 0 || index >= files.length) return false;
    unawaited(sound.effect([files[index]]));
    return true;
  }

  /// Telefon w roli pilota pokazuje swój widok, nie widowisko.
  bool get _isPilot =>
      ref.read(routerProvider).routerDelegate.currentConfiguration.uri.path ==
      '/pilot';

  void _onTournament(TournamentState? before, TournamentState? after) {
    if (_isPilot) return;
    final sound = ref.read(soundPlayerProvider);
    if (jokerJustPlayed(before, after)) unawaited(sound.effect(Sfx.joker));
    final started =
        after != null &&
        after.playedCount == 0 &&
        before?.tournament.id != after.tournament.id;
    if (started) unawaited(sound.effect(Sfx.start));

    final clips = ref.read(settingsProvider).aiClips
        ? ref.read(mediaLibraryProvider).value?.aiClips
        : null;
    ref.read(showProvider.notifier).add([
      ...cardStepsAfter(before, after),
      ...showStepsAfter(before, after, aiClips: clips ?? const []),
    ]);
  }

  void _onQueue(List<ShowStep>? before, List<ShowStep> queue) {
    final step = queue.isEmpty ? null : queue.first;
    if (before != null && before.isNotEmpty && identical(before.first, step)) {
      return;
    }
    final sound = ref.read(soundPlayerProvider)..duck(step is VideoStep);
    switch (step) {
      case ResultStep(:final taunt):
        unawaited(sound.effect(taunt == null ? Sfx.result : Sfx.streak));
      case HalftimeStep():
        unawaited(sound.effect(Sfx.halftime));
      case CardStep():
        unawaited(sound.effect(Sfx.card));
      case VideoStep():
        sound.stopEffect();
      case final ChampionStep champion:
        // Poza powiadomieniem kolejki, bo zmienia ją jeszcze raz.
        scheduleMicrotask(() {
          if (!mounted) return;
          ref.read(showProvider.notifier).finish(champion);
          ref.read(routerProvider).go('/mistrz');
        });
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(tournamentProvider, (before, after) {
        // Pierwsze wczytanie to nie wydarzenie.
        if (before == null || !before.hasValue || !after.hasValue) return;
        _onTournament(before.value, after.value);
      })
      ..listen(showProvider, _onQueue)
      // Działają w tle od startu: media, odliczanie kart i telefony.
      ..watch(mediaLibraryProvider)
      ..watch(cardTableProvider)
      ..watch(pilotHostProvider);
    final queue = ref.watch(showProvider);
    final step = queue.isEmpty ? null : queue.first;

    final breakEnd = ref.watch(breakProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (breakEnd != null) BreakView(key: ValueKey(breakEnd), end: breakEnd),
        if (step != null && step is! ChampionStep)
          _StepView(
            key: ObjectKey(step),
            step: step,
            videoVolume: ref.watch(settingsProvider).videoVolume,
            onDone: () => ref.read(showProvider.notifier).finish(step),
          ),
      ],
    );
  }
}

class _StepView extends StatefulWidget {
  const _StepView({
    super.key,
    required this.step,
    required this.videoVolume,
    required this.onDone,
  });

  final ShowStep step;
  final double videoVolume;
  final VoidCallback onDone;

  @override
  State<_StepView> createState() => _StepViewState();
}

class _StepViewState extends State<_StepView> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Film kończy się sam, reszta znika po chwili albo po kliknięciu.
    final duration = switch (widget.step) {
      ResultStep(:final taunt, :final awards) =>
        taunt != null
            ? 8
            : awards.isNotEmpty
            ? 6
            : 4,
      HalftimeStep() => 10,
      VideoStep() || CardStep() || ChampionStep() => 0,
    };
    if (duration > 0) _timer = Timer(Duration(seconds: duration), _done);
  }

  void _done() {
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: switch (widget.step) {
        VideoStep(:final path) => VideoView(
          path: path,
          volume: widget.videoVolume,
          onDone: _done,
        ),
        final ResultStep step => _Tappable(
          onTap: _done,
          child: ResultView(step: step),
        ),
        final HalftimeStep step => _Tappable(
          onTap: _done,
          child: HalftimeView(step: step),
        ),
        final CardStep step => _Tappable(
          onTap: _done,
          child: CardShowView(step: step, onDone: _done),
        ),
        ChampionStep() => const SizedBox.shrink(),
      },
    );
  }
}

class _Tappable extends StatelessWidget {
  const _Tappable({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox.expand(child: child),
    );
  }
}
