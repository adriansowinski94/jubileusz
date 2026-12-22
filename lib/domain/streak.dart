/// Trwająca seria wygranych.
class Streak {
  const Streak(this.player, this.length);

  /// Od tylu wygranych z rzędu gracz „płonie”.
  static const hotFrom = 3;

  /// Liczy serię na końcu listy zwycięzców (w kolejności rozegrania).
  factory Streak.of(List<int> winners) {
    if (winners.isEmpty) return const Streak(0, 0);
    final player = winners.last;
    var length = 0;
    for (final winner in winners.reversed) {
      if (winner != player) break;
      length++;
    }
    return Streak(player, length);
  }

  /// 1, 2 albo 0, gdy nic jeszcze nie rozegrano.
  final int player;
  final int length;

  bool get isHot => length >= hotFrom;
}

/// Docinki dla przegrywającego podczas serii rywala.
class TrashTalk {
  const TrashTalk._();

  static const _lines = [
    '{L}, pad działa. Sprawdzaliśmy.',
    '{L}, może poziom łatwy? Nikomu nie powiemy.',
    '{W} gra już jedną ręką, {L}. Drugą trzyma puchar.',
    '{L}, to była rozgrzewka… prawda?',
    'Uwaga, zgubiono formę. Znalazcę prosimy o kontakt z {L}.',
    '{L}, ekran jest z przodu.',
    '{W} zamawia już ramkę na dyplom.',
    '{L}, nawet samouczek zaczyna się martwić.',
    'Seria trwa {N} gry i końca nie widać. Trzymaj się, {L}.',
    '{L}, Joker to nie ozdoba. Kiedyś trzeba go użyć.',
    '{W} pyta, czy może grać z zamkniętymi oczami.',
    '{L}, to nie lag. To {W}.',
  ];

  /// Ten sam [index] zawsze daje ten sam tekst (na każdym urządzeniu).
  static String line({
    required String winner,
    required String loser,
    required int streak,
    required int index,
  }) => _lines[index % _lines.length]
      .replaceAll('{W}', winner)
      .replaceAll('{L}', loser)
      .replaceAll('{N}', '$streak');
}
