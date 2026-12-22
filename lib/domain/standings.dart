/// Rozegrana gra widziana przez tabelę wyników.
class PlayedGame {
  const PlayedGame({
    required this.winner,
    required this.pointsP1,
    required this.pointsP2,
    required this.category,
  });

  final int winner;
  final int pointsP1;
  final int pointsP2;
  final String category;
}

/// Bilans kategorii (liczba wygranych gier).
class CategoryRecord {
  const CategoryRecord(this.name, this.winsP1, this.winsP2);

  final String name;
  final int winsP1;
  final int winsP2;

  /// Król kategorii: 1, 2 albo 0 przy remisie.
  int get king => winsP1 == winsP2 ? 0 : (winsP1 > winsP2 ? 1 : 2);
}

class Standings {
  const Standings._(this.p1, this.p2, this.categories);

  factory Standings.from(Iterable<PlayedGame> games) {
    var p1 = 0;
    var p2 = 0;
    final wins = <String, (int, int)>{};
    for (final g in games) {
      p1 += g.pointsP1;
      p2 += g.pointsP2;
      final (a, b) = wins[g.category] ?? (0, 0);
      wins[g.category] = g.winner == 1 ? (a + 1, b) : (a, b + 1);
    }
    return Standings._(p1, p2, [
      for (final e in wins.entries)
        CategoryRecord(e.key, e.value.$1, e.value.$2),
    ]);
  }

  final int p1;
  final int p2;
  final List<CategoryRecord> categories;

  /// Prowadzący: 1, 2 albo 0 przy remisie.
  int get leader => p1 == p2 ? 0 : (p1 > p2 ? 1 : 2);

  /// Po ilu grach jest półmetek.
  static int halftimeAfter(int gameCount) => (gameCount + 1) ~/ 2;
}
