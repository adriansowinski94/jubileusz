import 'standings.dart';

/// Punkty obu graczy po kolejnych grach – dane do wykresu przebiegu.
class Timeline {
  const Timeline._(this.p1, this.p2);

  /// [games] w kolejności rozegrania.
  factory Timeline.from(Iterable<PlayedGame> games) {
    final p1 = [0];
    final p2 = [0];
    for (final g in games) {
      p1.add(p1.last + g.pointsP1);
      p2.add(p2.last + g.pointsP2);
    }
    return Timeline._(p1, p2);
  }

  /// Zaczynają się od 0, więc mają o jeden element więcej niż gier.
  final List<int> p1;
  final List<int> p2;

  int get games => p1.length - 1;

  int get top => p1.last > p2.last ? p1.last : p2.last;
}
