/// Sposób wpisywania wyniku (kolumna `score_type`).
enum ScoreType {
  wins('Do N wygranych'),
  match('Mecz (bramki, punkty)'),
  points('Gra na punkty'),
  place('Miejsca (niższe wygrywa)'),
  aggregate('Grupa gier'),
  single('Tylko zwycięzca');

  const ScoreType(this.label);

  final String label;

  static ScoreType fromName(String? name) {
    for (final t in values) {
      if (t.name == name) return t;
    }
    return single;
  }
}

/// Wynik jednej gry z grupy: [winner] to 1, 2 albo null (jeszcze nie grana).
class SubScore {
  const SubScore(this.name, this.winner);

  factory SubScore.fromJson(Map<String, dynamic> json) =>
      SubScore(json['name'] as String? ?? '', json['winner'] as int?);

  final String name;
  final int? winner;

  Map<String, dynamic> toJson() => {'name': name, 'winner': winner};
}

/// Ocena wpisanego wyniku.
class ResultCheck {
  const ResultCheck({
    this.winner,
    this.score1,
    this.score2,
    this.problem,
    this.warning,
    this.isTie = false,
  });

  final int? winner;
  final int? score1;
  final int? score2;

  /// Blokuje zapis.
  final String? problem;

  /// Tylko ostrzega (np. mecz skrócony za zgodą obu).
  final String? warning;
  final bool isTie;

  bool get canSave => winner != null && problem == null;
}

class ResultRules {
  const ResultRules._();

  static const tieMessage = 'Remis – zagrajcie dogrywkę i wpiszcie jej wynik.';

  static ResultCheck evaluate({
    required ScoreType type,
    int? target,
    int? score1,
    int? score2,
    int? pickedWinner,
    List<SubScore> subScores = const [],
  }) {
    if (type == ScoreType.single) {
      return ResultCheck(
        winner: pickedWinner,
        problem: pickedWinner == null ? 'Wskaż zwycięzcę.' : null,
      );
    }

    if (type == ScoreType.aggregate && subScores.isNotEmpty) {
      final s1 = subScores.where((s) => s.winner == 1).length;
      final s2 = subScores.where((s) => s.winner == 2).length;
      final open = subScores.length - s1 - s2;
      if (s1 + s2 == 0) {
        return const ResultCheck(problem: 'Zaznacz, kto wygrał każdą grę.');
      }
      if (s1 == s2) {
        return ResultCheck(
          score1: s1,
          score2: s2,
          problem: open > 0 ? 'Zaznacz pozostałe gry.' : tieMessage,
          isTie: open == 0,
        );
      }
      return ResultCheck(
        winner: s1 > s2 ? 1 : 2,
        score1: s1,
        score2: s2,
        warning: open > 0 ? 'Nierozegrane gry: $open.' : null,
      );
    }

    if (score1 == null || score2 == null) {
      return const ResultCheck(problem: 'Wpisz wynik obu graczy.');
    }
    if (score1 == score2) {
      return ResultCheck(
        score1: score1,
        score2: score2,
        problem: tieMessage,
        isTie: true,
      );
    }
    if (type == ScoreType.place && (score1 < 1 || score2 < 1)) {
      return ResultCheck(
        score1: score1,
        score2: score2,
        problem: 'Miejsca liczymy od 1.',
      );
    }

    final higher = score1 > score2 ? 1 : 2;
    final best = score1 > score2 ? score1 : score2;
    return ResultCheck(
      winner: type == ScoreType.place ? 3 - higher : higher,
      score1: score1,
      score2: score2,
      warning: type == ScoreType.wins && target != null && best != target
          ? 'Ta gra jest do $target wygranych.'
          : null,
    );
  }
}
