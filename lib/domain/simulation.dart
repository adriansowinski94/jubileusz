import 'dart:math';

import 'favorite.dart';
import 'result_rules.dart';

/// Losowe, ale prawidłowe wyniki do próbnego turnieju.
class Simulation {
  const Simulation._();

  static (ResultCheck, List<SubScore>) play({
    required ScoreType type,
    required int? target,
    required List<String> components,
    required Favorite favorite,
    required Random random,
  }) {
    // Faworyt wygrywa częściej – zgodnie z kursami.
    final chance1 = 1 / favorite.oddsP1;
    final chance2 = 1 / favorite.oddsP2;
    final winner = random.nextDouble() * (chance1 + chance2) < chance1 ? 1 : 2;

    if (type == ScoreType.aggregate && components.isNotEmpty) {
      final majority = components.length ~/ 2 + 1;
      final wins = majority + random.nextInt(components.length - majority + 1);
      final winners = [
        for (var i = 0; i < components.length; i++)
          i < wins ? winner : 3 - winner,
      ]..shuffle(random);
      final subs = [
        for (final (i, name) in components.indexed) SubScore(name, winners[i]),
      ];
      return (ResultRules.evaluate(type: type, subScores: subs), subs);
    }

    final (best, worst) = switch (type) {
      ScoreType.wins => _upTo(target ?? 3, random),
      ScoreType.aggregate => (4, random.nextInt(4)),
      ScoreType.match => _above(random.nextInt(4), 3, random),
      ScoreType.points => _above(40 + random.nextInt(60), 50, random),
      // Niższe miejsce wygrywa.
      ScoreType.place => _below(random),
      ScoreType.single => (0, 0),
    };
    final check = ResultRules.evaluate(
      type: type,
      target: target,
      score1: winner == 1 ? best : worst,
      score2: winner == 1 ? worst : best,
      pickedWinner: winner,
    );
    return (check, const []);
  }

  static (int, int) _upTo(int target, Random random) {
    final wins = max(1, target);
    return (wins, random.nextInt(wins));
  }

  static (int, int) _above(int loser, int spread, Random random) =>
      (loser + 1 + random.nextInt(spread), loser);

  static (int, int) _below(Random random) {
    final winner = 1 + random.nextInt(3);
    return (winner, winner + 1 + random.nextInt(4));
  }
}
