/// Jedna gra w historii pojedynków.
class RivalGame {
  const RivalGame({
    required this.name,
    required this.category,
    required this.winner,
    required this.points,
  });

  final String name;
  final String category;
  final int winner;
  final int points;
}

/// Zakończony turniej w historii.
class RivalTournament {
  const RivalTournament({required this.champion, required this.games});

  final int champion;

  /// W kolejności grania.
  final List<RivalGame> games;
}

/// Bilans dwóch graczy: wygrane pierwszego i drugiego.
class HeadToHead {
  const HeadToHead(this.name, this.winsP1, this.winsP2);

  final String name;
  final int winsP1;
  final int winsP2;

  int get total => winsP1 + winsP2;

  /// 1, 2 albo 0 przy remisie.
  int get leader => winsP1 == winsP2 ? 0 : (winsP1 > winsP2 ? 1 : 2);
}

/// Statystyki ze wszystkich turniejów.
class Rivalry {
  const Rivalry._({
    required this.titles,
    required this.games,
    required this.points,
    required this.longestStreak,
    required this.byCategory,
    required this.byGame,
  });

  /// [tournaments] od najstarszego.
  factory Rivalry.from(List<RivalTournament> tournaments) {
    final titles = [0, 0];
    final games = [0, 0];
    final points = [0, 0];
    final best = [0, 0];
    final categories = <String, List<int>>{};
    final names = <String, List<int>>{};
    var runner = 0;
    var run = 0;
    for (final t in tournaments) {
      if (t.champion == 1 || t.champion == 2) titles[t.champion - 1]++;
      for (final g in t.games) {
        final i = g.winner - 1;
        games[i]++;
        points[i] += g.points;
        (categories[g.category] ??= [0, 0])[i]++;
        (names[g.name] ??= [0, 0])[i]++;
        run = runner == g.winner ? run + 1 : 1;
        runner = g.winner;
        if (run > best[i]) best[i] = run;
      }
    }
    List<HeadToHead> table(Map<String, List<int>> wins) =>
        [
          for (final e in wins.entries)
            HeadToHead(e.key, e.value[0], e.value[1]),
        ]..sort((a, b) {
          final byTotal = b.total.compareTo(a.total);
          return byTotal != 0 ? byTotal : a.name.compareTo(b.name);
        });
    return Rivalry._(
      titles: (titles[0], titles[1]),
      games: (games[0], games[1]),
      points: (points[0], points[1]),
      longestStreak: (best[0], best[1]),
      byCategory: table(categories),
      byGame: table(names),
    );
  }

  final (int, int) titles;
  final (int, int) games;
  final (int, int) points;
  final (int, int) longestStreak;
  final List<HeadToHead> byCategory;
  final List<HeadToHead> byGame;
}
