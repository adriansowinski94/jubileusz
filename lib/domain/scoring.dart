import 'favorite.dart';

/// Punkty za jedną grę.
class GamePoints {
  const GamePoints(this.p1, this.p2, this.bonuses);

  final int p1;
  final int p2;

  /// Zapisywane w bazie: `underdog`, `joker`, `lost_joker`.
  final List<String> bonuses;
}

/// Zasady punktacji – jedyne miejsce, w którym liczymy punkty.
class ScoringRules {
  const ScoringRules._();

  static const baseJokers = 3;
  static const underdogBonus = 1;
  static const jokerMultiplier = 2;
  static const lostJokerPoints = 1;

  /// Punkty za grę: zwycięzca dostaje wagę gry, +1 gdy faworytem był rywal,
  /// a z Jokerem wszystko ×2. Joker przegranego daje zwycięzcy +1.
  static GamePoints points({
    required int winner,
    required int weight,
    required Favorite favorite,
    required bool jokerP1,
    required bool jokerP2,
  }) {
    assert(winner == 1 || winner == 2, 'winner musi być 1 albo 2');
    final winnerJoker = winner == 1 ? jokerP1 : jokerP2;
    final loserJoker = winner == 1 ? jokerP2 : jokerP1;
    final bonuses = <String>[];

    var total = weight;
    if (favorite.isUnderdog(winner)) {
      total += underdogBonus;
      bonuses.add('underdog');
    }
    if (winnerJoker) {
      total *= jokerMultiplier;
      bonuses.add('joker');
    }
    if (loserJoker) {
      total += lostJokerPoints;
      bonuses.add('lost_joker');
    }
    return winner == 1
        ? GamePoints(total, 0, bonuses)
        : GamePoints(0, total, bonuses);
  }

  static String bonusLabel(String id) => switch (id) {
    'underdog' => '+$underdogBonus za pokonanie faworyta',
    'joker' => 'Joker ×$jokerMultiplier',
    'lost_joker' => '+$lostJokerPoints za Jokera rywala',
    _ => id,
  };
}
