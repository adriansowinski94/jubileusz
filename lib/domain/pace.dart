/// Tempo turnieju: ile trwa, ile zajmuje gra i kiedy skończycie.
class Pace {
  const Pace({this.elapsed, this.perGame, this.finish});

  /// Turniej założony wcześniej niż tyle przed pierwszym wynikiem liczymy
  /// od pierwszego wyniku (kreator można przejść dzień przed graniem).
  static const _setupLimit = Duration(hours: 3);

  /// [playedAt] to godziny zapisania wyników, w kolejności grania.
  factory Pace.from({
    required DateTime? startedAt,
    required List<DateTime> playedAt,
    required int remaining,
    required DateTime now,
  }) {
    if (playedAt.isEmpty) {
      final fresh =
          startedAt != null && now.difference(startedAt) < _setupLimit;
      return Pace(elapsed: fresh ? now.difference(startedAt) : null);
    }
    final first = playedAt.first;
    final last = playedAt.last;
    final counted =
        startedAt != null &&
        startedAt.isBefore(first) &&
        first.difference(startedAt) < _setupLimit;
    final start = counted ? startedAt : first;
    final end = remaining == 0 ? last : now;

    final gaps = [
      if (counted) first.difference(start),
      for (var i = 1; i < playedAt.length; i++)
        playedAt[i].difference(playedAt[i - 1]),
    ]..sort();
    // Mediana: jedna długa przerwa na pizzę nie psuje prognozy.
    final perGame = gaps.length < 2 ? null : gaps[gaps.length ~/ 2];
    DateTime? finish;
    if (remaining == 0) {
      finish = last;
    } else if (perGame != null) {
      final planned = last.add(perGame);
      final current = planned.isBefore(now) ? now : planned;
      finish = current.add(perGame * (remaining - 1));
    }
    return Pace(
      elapsed: end.difference(start),
      perGame: perGame,
      finish: finish,
    );
  }

  final Duration? elapsed;

  /// Typowy czas jednej gry (od wyniku do wyniku).
  final Duration? perGame;
  final DateTime? finish;

  static String format(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    if (hours == 0) return '$minutes min';
    return '$hours h ${minutes.toString().padLeft(2, '0')} min';
  }

  static String clock(DateTime time) =>
      '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
}
