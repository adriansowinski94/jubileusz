import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/domain/draws.dart';
import 'package:jubileusz/domain/game_picker.dart';
import 'package:jubileusz/domain/standings.dart';

void main() {
  final random = Random(7);

  group('Losowania', () {
    const pool = ['A', 'B', 'C', 'D'];

    test('drużyny się nie powtarzają, zmiana tylko raz', () {
      for (var i = 0; i < 50; i++) {
        var result = const DrawResult();
        DrawResult next(int player) => DrawEngine.draw(
          type: DrawType.teamsReroll,
          pool: pool,
          current: result,
          random: random,
          player: player,
        );
        result = next(1);
        result = next(2);
        expect(result.p1, isNot(result.p2));
        final before = result.p1;
        expect(
          DrawEngine.canDraw(DrawType.teamsReroll, result, player: 1),
          isTrue,
        );
        result = next(1);
        expect(result.p1, isNot(before));
        expect(result.p1, isNot(result.p2));
        expect(result.rerollP1, isTrue);
        expect(result.rerollP2, isFalse);
        expect(
          DrawEngine.canDraw(DrawType.teamsReroll, result, player: 1),
          isFalse,
        );
      }
    });

    test('strony i kolejność', () {
      final sides = DrawEngine.draw(
        type: DrawType.vsAssign,
        pool: const ['Wschód', 'Zachód'],
        current: const DrawResult(),
        random: random,
      );
      expect({sides.p1, sides.p2}, {'Wschód', 'Zachód'});

      final order = DrawEngine.draw(
        type: DrawType.order,
        pool: pool,
        current: const DrawResult(),
        random: random,
      );
      expect(order.order.toSet(), pool.toSet());
    });

    test('zapis do bazy i odczyt', () {
      const result = DrawResult(p1: 'A', p2: 'B', rerollP2: true);
      final copy = DrawResult.fromJson(result.toJson());
      expect(copy.p1, 'A');
      expect(copy.p2, 'B');
      expect(copy.rerollP1, isFalse);
      expect(copy.rerollP2, isTrue);
    });
  });

  group('Wybór gier', () {
    // 30 gier w 3 kategoriach po 10.
    final pool = [for (var i = 0; i < 30; i++) PickItem(i + 1, i % 3 + 1)];

    test('limity są dokładne, zaznaczone gry zostają', () {
      for (var i = 0; i < 50; i++) {
        final picked = GamePicker.pick(
          pool: pool,
          count: 12,
          random: random,
          quotas: const {1: 4, 2: 0},
          locked: const {1, 3},
        );
        expect(picked.length, 12);
        expect(picked.toSet().length, 12);
        expect(picked, containsAll([1, 3]));
        int inCategory(int c) => picked
            .where((id) => pool.firstWhere((g) => g.id == id).categoryId == c)
            .length;
        expect(inCategory(1), 4);
        expect(inCategory(2), 0);
        expect(inCategory(3), 8);
      }
    });

    test('niemożliwe limity dają komunikat', () {
      void expectFail(int count, Map<int, int> quotas, [Set<int>? locked]) =>
          expect(
            () => GamePicker.pick(
              pool: pool,
              count: count,
              random: random,
              quotas: quotas,
              locked: locked ?? const {},
            ),
            throwsA(isA<PickException>()),
          );
      expectFail(31, const {});
      expectFail(5, const {1: 4, 2: 4});
      expectFail(20, const {1: 11});
      expectFail(26, const {1: 1, 2: 1});
      expectFail(5, const {1: 0}, const {1});
    });
  });

  test('Tabela: suma, lider i Królowie kategorii', () {
    final table = Standings.from(const [
      PlayedGame(winner: 1, pointsP1: 3, pointsP2: 0, category: 'Sport'),
      PlayedGame(winner: 2, pointsP1: 0, pointsP2: 2, category: 'Sport'),
      PlayedGame(winner: 2, pointsP1: 0, pointsP2: 4, category: 'Party'),
    ]);
    expect(table.p1, 3);
    expect(table.p2, 6);
    expect(table.leader, 2);
    expect(table.categories.firstWhere((c) => c.name == 'Sport').king, 0);
    expect(table.categories.firstWhere((c) => c.name == 'Party').king, 2);
  });

  test('Półmetek zaokrągla w górę', () {
    expect(Standings.halftimeAfter(25), 13);
    expect(Standings.halftimeAfter(26), 13);
  });
}
