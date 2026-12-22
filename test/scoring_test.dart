import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/domain/favorite.dart';
import 'package:jubileusz/domain/pot.dart';
import 'package:jubileusz/domain/rules_text.dart';
import 'package:jubileusz/domain/scoring.dart';

void main() {
  GamePoints score({
    int winner = 1,
    int weight = 2,
    Favorite favorite = Favorite.even,
    bool j1 = false,
    bool j2 = false,
  }) => ScoringRules.points(
    winner: winner,
    weight: weight,
    favorite: favorite,
    jokerP1: j1,
    jokerP2: j2,
  );

  group('Punkty', () {
    test('zwykła wygrana daje wagę gry, przegrany nic', () {
      expect(score(weight: 1).p1, 1);
      expect(score(weight: 3).p1, 3);
      expect(score().p2, 0);
      expect(score(winner: 2).p2, 2);
      expect(score(winner: 2).p1, 0);
    });

    test('+1 za pokonanie faworyta, faworyt bez bonusu', () {
      expect(score(favorite: Favorite.p2Light).p1, 3);
      expect(score(favorite: Favorite.p2Strong).p1, 3);
      expect(score(favorite: Favorite.p1Strong).p1, 2);
      expect(score(winner: 2, favorite: Favorite.p1Light).p2, 3);
    });

    test('Joker podwaja wszystko, także bonus', () {
      expect(score(j1: true).p1, 4);
      expect(score(favorite: Favorite.p2Strong, j1: true).p1, 6);
      expect(score(weight: 3, favorite: Favorite.p2Light, j1: true).p1, 8);
    });

    test('Joker przegranego daje rywalowi +1, już bez podwajania', () {
      final result = score(j2: true);
      expect(result.p1, 3);
      expect(result.p2, 0);
      expect(result.bonuses, ['lost_joker']);
      expect(score(j1: true, j2: true).p1, 5);
    });
  });

  group('Faworyt', () {
    test('zapis w bazie i odczyt', () {
      for (final f in Favorite.values) {
        expect(Favorite.fromValue(f.value), f);
      }
      expect(Favorite.fromValue(null), Favorite.even);
    });

    test('kurs faworyta jest niższy', () {
      expect(Favorite.p1Strong.oddsP1, lessThan(Favorite.p1Strong.oddsP2));
      expect(Favorite.p2Light.oddsP2, lessThan(Favorite.p2Light.oddsP1));
      expect(Favorite.even.oddsP1, Favorite.even.oddsP2);
    });
  });

  group('Pula', () {
    test('wpisowe + stawka × kurs, razy boost', () {
      final part = PotRules.contribution(
        rate: 0.2,
        favorite: Favorite.p1Strong,
        winner: 2,
      );
      expect(part, 0.6);
      expect(PotRules.total(entryFee: 5, contributions: [part, 0.4]), 11);
      expect(
        PotRules.total(entryFee: 5, contributions: [part, 0.4], boost: 1.5),
        16.5,
      );
    });

    test('prognoza ma sensowne granice', () {
      final range = PotRules.forecast(
        entryFee: 5,
        rate: 0.2,
        favorites: List.filled(26, Favorite.even),
      );
      expect(range.min, range.max);
      expect(range.min, closeTo(19.62, 0.01));
    });

    test('format po polsku', () {
      expect(PotRules.format(16.5), '16,50 zł');
    });
  });

  test('Przykłady w zasadach zgadzają się z punktacją', () {
    expect([for (final e in buildRulesExamples()) e.$2], [2, 3, 4, 6, 3]);
  });
}
