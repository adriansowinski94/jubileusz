import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/domain/result_rules.dart';

void main() {
  test('Do N wygranych: wygrywa wyższy, przerwany mecz tylko ostrzega', () {
    final full = ResultRules.evaluate(
      type: ScoreType.wins,
      target: 5,
      score1: 5,
      score2: 3,
    );
    expect(full.winner, 1);
    expect(full.warning, isNull);

    final short = ResultRules.evaluate(
      type: ScoreType.wins,
      target: 5,
      score1: 2,
      score2: 3,
    );
    expect(short.winner, 2);
    expect(short.warning, isNotNull);
    expect(short.canSave, isTrue);
  });

  test('Remis i pusty wynik blokują zapis', () {
    final tie = ResultRules.evaluate(
      type: ScoreType.match,
      score1: 2,
      score2: 2,
    );
    expect(tie.isTie, isTrue);
    expect(tie.canSave, isFalse);
    expect(
      ResultRules.evaluate(type: ScoreType.points, score1: 10).canSave,
      isFalse,
    );
  });

  test('Miejsca: wygrywa niższa liczba', () {
    final result = ResultRules.evaluate(
      type: ScoreType.place,
      score1: 4,
      score2: 1,
    );
    expect(result.winner, 2);
    expect(
      ResultRules.evaluate(type: ScoreType.place, score1: 0, score2: 1).canSave,
      isFalse,
    );
  });

  test('Tylko zwycięzca', () {
    expect(ResultRules.evaluate(type: ScoreType.single).canSave, isFalse);
    expect(
      ResultRules.evaluate(type: ScoreType.single, pickedWinner: 2).winner,
      2,
    );
  });

  test('Grupa gier: suma wygranych i dogrywka przy remisie', () {
    final tie = ResultRules.evaluate(
      type: ScoreType.aggregate,
      subScores: const [SubScore('DIRT 5', 1), SubScore('WRC', 2)],
    );
    expect(tie.isTie, isTrue);
    expect(tie.canSave, isFalse);

    final decided = ResultRules.evaluate(
      type: ScoreType.aggregate,
      subScores: const [
        SubScore('DIRT 5', 1),
        SubScore('WRC', 2),
        SubScore('Dogrywka', 2),
      ],
    );
    expect(decided.winner, 2);
    expect(decided.score1, 1);
    expect(decided.score2, 2);
  });

  test('Grupa bez listy gier liczy wpisane sumy', () {
    expect(
      ResultRules.evaluate(
        type: ScoreType.aggregate,
        score1: 4,
        score2: 3,
      ).winner,
      1,
    );
  });
}
