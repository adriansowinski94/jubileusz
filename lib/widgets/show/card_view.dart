import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../domain/cards.dart';
import '../../state/show_steps.dart';
import '../../state/tournament_controller.dart';
import '../card_face.dart';

/// Zagrana karta na całym ekranie: odliczanie, a potem rozstrzygnięcie.
class CardShowView extends ConsumerStatefulWidget {
  const CardShowView({super.key, required this.step, required this.onDone});

  final CardStep step;
  final VoidCallback onDone;

  @override
  ConsumerState<CardShowView> createState() => _CardShowViewState();
}

class _CardShowViewState extends ConsumerState<CardShowView> {
  Timer? _closing;
  late final Timer _limit;

  @override
  void initState() {
    super.initState();
    // Bez sieci rozstrzygnięcie może nie przyjść – nie blokujemy ekranu.
    _limit = Timer(
      CardRules.reactionWindow + const Duration(seconds: 12),
      _close,
    );
  }

  void _close() {
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _closing?.cancel();
    _limit.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tournamentProvider).value;
    final game = state?.gameById(widget.step.gameId);
    CardPlay? play;
    if (game != null) {
      for (final p in game.plays) {
        if (p.id == widget.step.playId) play = p;
      }
    }
    if (state == null || play == null) {
      _closing ??= Timer(Duration.zero, _close);
      return const SizedBox.shrink();
    }
    if (!play.isPending) {
      _closing ??= Timer(const Duration(seconds: 4), _close);
    }
    final t = state.tournament;
    return ColoredBox(
      color: AppColors.background.withValues(alpha: 0.94),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 760,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${t.nameOf(play.player).toUpperCase()} ZAGRYWA KARTĘ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: t.colorOf(play.player),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutBack,
                    builder: (context, value, child) => Transform.scale(
                      scale: value,
                      child: Transform.rotate(
                        angle: (1 - value) * 3,
                        child: child,
                      ),
                    ),
                    child: CardFace(card: play.card),
                  ),
                  const SizedBox(height: 24),
                  if (play.isPending)
                    _Countdown(rival: t.nameOf(3 - play.player))
                  else
                    Text(
                      cardOutcome(play, t),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: AppColors.gold,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Co się stało z zagraną kartą – tekst na ekran i do listy w grze.
String cardOutcome(CardPlay play, Tournament t) {
  final choice = play.choice;
  final target = t.nameOf(3 - play.beneficiary);
  return switch (play.status) {
    PlayStatus.pending => 'Czekamy na odpowiedź',
    PlayStatus.blocked => 'Zablokowana Tarczą!',
    PlayStatus.reflected =>
      'Lustro! Kartę przejmuje ${t.nameOf(play.beneficiary)}.',
    PlayStatus.active =>
      choice == null ? 'Karta działa!' : '$target gra: $choice',
  };
}

/// Odliczanie jest zawsze, także gdy rywal nie ma czym odpowiedzieć –
/// inaczej zdradzałoby, co ma na ręku.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.rival});

  final String rival;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$rival, masz chwilę na odpowiedź',
          style: const TextStyle(fontSize: 22),
        ),
        const SizedBox(height: 12),
        const CountdownBar(),
      ],
    );
  }
}

/// Pasek kurczący się przez czas na odpowiedź.
class CountdownBar extends StatelessWidget {
  const CountdownBar({super.key});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: CardRules.reactionWindow,
      builder: (context, value, _) => LinearProgressIndicator(
        value: value,
        minHeight: 10,
        borderRadius: BorderRadius.circular(5),
        color: AppColors.gold,
      ),
    );
  }
}
