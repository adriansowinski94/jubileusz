import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/scoring.dart';
import '../../state/show_steps.dart';
import '../award_chip.dart';

/// Wielki wynik gry: zwycięzca, wyskakujące punkty i ewentualna seria.
class ResultView extends StatelessWidget {
  const ResultView({super.key, required this.step});

  final ResultStep step;

  @override
  Widget build(BuildContext context) {
    final game = step.game;
    final winner = game.winner ?? 1;
    final color = step.tournament.colorOf(winner);
    final points = game.pointsP1 + game.pointsP2;
    final taunt = step.taunt;
    return _Backdrop(
      color: color,
      children: [
        Text(
          game.game.shortName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, color: AppColors.textMuted),
        ),
        const SizedBox(height: 8),
        _Pop(
          child: Text(
            step.tournament.nameOf(winner).toUpperCase(),
            style: TextStyle(
              fontSize: 88,
              fontWeight: FontWeight.w900,
              letterSpacing: 4,
              color: color,
              shadows: [Shadow(color: color, blurRadius: 48)],
            ),
          ),
        ),
        _Pop(
          delay: 0.35,
          child: Text(
            '+$points',
            style: const TextStyle(fontSize: 140, fontWeight: FontWeight.w900),
          ),
        ),
        for (final bonus in game.bonuses)
          Text(
            ScoringRules.bonusLabel(bonus),
            style: const TextStyle(fontSize: 22, color: AppColors.gold),
          ),
        if (taunt != null) ...[
          const SizedBox(height: 24),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Flame(),
              Text(
                ' ${step.streak.length} Z RZĘDU ',
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  color: Colors.deepOrangeAccent,
                ),
              ),
              const _Flame(),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            taunt,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontStyle: FontStyle.italic),
          ),
        ],
        if (step.awards.isNotEmpty) ...[
          const SizedBox(height: 24),
          _Pop(
            delay: 0.5,
            child: AwardWrap(
              tournament: step.tournament,
              awards: step.awards,
              showPlayer: true,
            ),
          ),
        ],
      ],
    );
  }
}

/// Półmetek z bieżącym wynikiem.
class HalftimeView extends StatelessWidget {
  const HalftimeView({super.key, required this.step});

  final HalftimeStep step;

  @override
  Widget build(BuildContext context) {
    final state = step.state;
    final t = state.tournament;
    return _Backdrop(
      color: AppColors.gold,
      children: [
        const _Pop(
          child: Text(
            'PÓŁMETEK',
            style: TextStyle(
              fontSize: 96,
              fontWeight: FontWeight.w900,
              letterSpacing: 8,
              color: AppColors.gold,
              shadows: [Shadow(color: AppColors.gold, blurRadius: 48)],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Score(t.player1.name, state.standings.p1, t.color1),
            const SizedBox(width: 64),
            _Score(t.player2.name, state.standings.p2, t.color2),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Przerwa! Potem ruletka Jokera.',
          style: TextStyle(fontSize: 24),
        ),
      ],
    );
  }
}

class _Score extends StatelessWidget {
  const _Score(this.name, this.points, this.color);

  final String name;
  final int points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(name, style: TextStyle(fontSize: 24, color: color)),
        Text(
          '$points',
          style: TextStyle(
            fontSize: 80,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Ciemne tło z poświatą; treść zmniejsza się, gdy ekran jest mały.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.color, required this.children});

  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          radius: 1.1,
          colors: [
            Color.alphaBlend(
              color.withValues(alpha: 0.35),
              AppColors.background,
            ),
            AppColors.background,
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(mainAxisSize: MainAxisSize.min, children: children),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wskakujący element; [delay] to część animacji (0–1).
class _Pop extends StatelessWidget {
  const _Pop({required this.child, this.delay = 0});

  final Widget child;
  final double delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      curve: Interval(delay, 1, curve: Curves.elasticOut),
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: child,
    );
  }
}

/// Migoczący płomień serii.
class _Flame extends StatefulWidget {
  const _Flame();

  @override
  State<_Flame> createState() => _FlameState();
}

class _FlameState extends State<_Flame> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.85, end: 1.2).animate(_controller),
      child: const Icon(
        Icons.local_fire_department,
        size: 56,
        color: Colors.deepOrangeAccent,
      ),
    );
  }
}
