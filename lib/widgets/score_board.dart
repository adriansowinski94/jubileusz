import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../data/tournament_repository.dart';
import '../domain/pot.dart';
import 'common.dart';

/// Wynik turnieju: punkty, Jokery, pula i postęp.
class ScoreBoard extends StatelessWidget {
  const ScoreBoard({super.key, required this.state});

  final TournamentState state;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _PlayerSide(state: state, player: 1)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  ':',
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900),
                ),
              ),
              Expanded(child: _PlayerSide(state: state, player: 2)),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: state.games.isEmpty
                ? 0
                : state.playedCount / state.games.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Gry: ${state.playedCount} / ${state.games.length}'),
              Text(
                'Pula: ${PotRules.format(state.pot)}',
                style: const TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlayerSide extends StatelessWidget {
  const _PlayerSide({required this.state, required this.player});

  final TournamentState state;
  final int player;

  @override
  Widget build(BuildContext context) {
    final t = state.tournament;
    final color = t.colorOf(player);
    final points = player == 1 ? state.standings.p1 : state.standings.p2;
    final streak = state.streak;
    final hot = streak.isHot && streak.player == player;
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            t.nameOf(player).toUpperCase(),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              color: color,
            ),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: points.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text(
              '${value.round()}',
              style: TextStyle(
                fontSize: 72,
                height: 1.1,
                fontWeight: FontWeight.w900,
                color: color,
                shadows: [Shadow(color: color, blurRadius: 24)],
              ),
            ),
          ),
        ),
        JokerDots(
          left: state.jokersLeft(player),
          total: state.jokersTotal(player),
          color: color,
        ),
        if (hot)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_fire_department,
                size: 18,
                color: Colors.deepOrangeAccent,
              ),
              Text(' ${streak.length} z rzędu'),
            ],
          ),
      ],
    );
  }
}
