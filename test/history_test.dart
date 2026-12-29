import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/domain/csv.dart';
import 'package:jubileusz/domain/favorite.dart';
import 'package:jubileusz/domain/pace.dart';
import 'package:jubileusz/domain/result_rules.dart';
import 'package:jubileusz/domain/rivalry.dart';
import 'package:jubileusz/domain/simulation.dart';

RivalGame _game(String name, int winner, {String category = 'Sport'}) =>
    RivalGame(name: name, category: category, winner: winner, points: 2);

void main() {
  final start = DateTime.utc(2027, 1, 30, 12);
  DateTime at(int minutes) => start.add(Duration(minutes: minutes));

  group('Tempo', () {
    test('Bez wyników nie ma prognozy', () {
      final pace = Pace.from(
        startedAt: start,
        playedAt: const [],
        remaining: 26,
        now: at(10),
      );
      expect(pace.elapsed, const Duration(minutes: 10));
      expect(pace.finish, isNull);
    });

    test('Długa przerwa nie psuje prognozy', () {
      final pace = Pace.from(
        startedAt: start,
        playedAt: [at(20), at(40), at(140), at(160)],
        remaining: 3,
        now: at(165),
      );
      expect(pace.perGame, const Duration(minutes: 20));
      expect(pace.finish, at(220));
      expect(pace.elapsed, const Duration(minutes: 165));
    });

    test('Przeciągnięta gra przesuwa koniec', () {
      final pace = Pace.from(
        startedAt: start,
        playedAt: [at(20), at(40)],
        remaining: 1,
        now: at(100),
      );
      expect(pace.finish, at(100));
    });

    test('Turniej założony dzień wcześniej liczy się od pierwszej gry', () {
      final pace = Pace.from(
        startedAt: start.subtract(const Duration(days: 1)),
        playedAt: [at(0), at(20), at(40)],
        remaining: 0,
        now: at(500),
      );
      expect(pace.elapsed, const Duration(minutes: 40));
      expect(pace.finish, at(40));
    });

    test('Zapis czasu', () {
      expect(Pace.format(const Duration(minutes: 45)), '45 min');
      expect(Pace.format(const Duration(minutes: 125)), '2 h 05 min');
      expect(Pace.clock(DateTime(2027, 1, 30, 21, 5)), '21:05');
    });
  });

  test('Bilans ze wszystkich turniejów', () {
    final stats = Rivalry.from([
      RivalTournament(
        champion: 1,
        games: [
          _game('A', 1),
          _game('B', 2, category: 'Party'),
          _game('A', 1),
        ],
      ),
      RivalTournament(champion: 2, games: [_game('A', 1), _game('B', 2)]),
    ]);
    expect(stats.titles, (1, 1));
    expect(stats.games, (3, 2));
    expect(stats.points, (6, 4));
    // Seria przechodzi na następny turniej.
    expect(stats.longestStreak, (2, 1));
    expect(stats.byGame.first.name, 'A');
    expect(stats.byGame.first.leader, 1);
    expect(stats.byCategory.first.total, 4);
    expect(Rivalry.from([]).games, (0, 0));
  });

  test('Symulacja zawsze daje wynik, który da się zapisać', () {
    final random = Random(7);
    for (final type in ScoreType.values) {
      for (final target in [null, 1, 2, 5, 10]) {
        for (var i = 0; i < 30; i++) {
          final (check, subs) = Simulation.play(
            type: type,
            target: target,
            components: i.isEven ? const [] : const ['x', 'y', 'z', 'q'],
            favorite: Favorite.even,
            random: random,
          );
          expect(check.canSave, isTrue, reason: '$type, do $target');
          if (type == ScoreType.aggregate && i.isOdd) {
            expect(subs, hasLength(4));
          }
        }
      }
    }
  });

  test('Mocny faworyt wygrywa symulacje częściej', () {
    final random = Random(1);
    var wins = 0;
    for (var i = 0; i < 400; i++) {
      final (check, _) = Simulation.play(
        type: ScoreType.single,
        target: null,
        components: const [],
        favorite: Favorite.p1Strong,
        random: random,
      );
      if (check.winner == 1) wins++;
    }
    expect(wins, greaterThan(240));
  });

  test('CSV dla polskiego Excela', () {
    final csv = buildCsv([
      ['Gra', 'Pula'],
      ['A; "B"', 1.5],
      [null, 3],
    ]);
    expect(csv, '\uFEFFGra;Pula\r\n"A; ""B""";1,50\r\n;3\r\n');
  });
}
