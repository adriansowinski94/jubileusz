import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/domain/ai_clip_plan.dart';
import 'package:jubileusz/domain/media_names.dart';
import 'package:jubileusz/domain/standings.dart';
import 'package:jubileusz/domain/streak.dart';
import 'package:jubileusz/domain/timeline.dart';

void main() {
  test('Seria liczy tylko ostatnie wygrane z rzędu', () {
    expect(Streak.of([]).length, 0);
    expect(Streak.of([1, 1, 2]).length, 1);
    final streak = Streak.of([2, 1, 1, 1]);
    expect(streak.player, 1);
    expect(streak.length, 3);
    expect(streak.isHot, isTrue);
    expect(Streak.of([1, 1]).isHot, isFalse);
  });

  test('Docinki mają wstawione imiona', () {
    for (var i = 0; i < 40; i++) {
      final line = TrashTalk.line(
        winner: 'Kokog',
        loser: 'Asinho',
        streak: 3,
        index: i,
      );
      expect(line, isNot(contains('{')));
      expect(line, anyOf(contains('Asinho'), contains('Kokog')));
    }
  });

  test('Filmy AI: bez powtórek, półmetka, pierwszej i ostatniej gry', () {
    for (final seed in ['a', 'turniej-26', 'x-y-z']) {
      final plan = AiClipPlan.build(seed: seed, games: 26, clips: 5);
      expect(plan.length, 5);
      expect(plan.values.toSet(), {0, 1, 2, 3, 4});
      expect(plan.keys, isNot(contains(13)));
      expect(plan.keys.every((n) => n >= 2 && n < 26), isTrue);
      expect(AiClipPlan.build(seed: seed, games: 26, clips: 5), plan);
    }
  });

  test('Filmy AI: krótki turniej i brak filmów', () {
    expect(AiClipPlan.build(seed: 'a', games: 26, clips: 0), isEmpty);
    expect(AiClipPlan.build(seed: 'a', games: 1, clips: 5), isEmpty);
    expect(AiClipPlan.build(seed: 'a', games: 3, clips: 5), isEmpty);
    expect(AiClipPlan.build(seed: 'a', games: 5, clips: 5).length, 2);
  });

  test('Nazwy mediów: z bazy albo z numeru gry', () {
    final saved = GameMedia.forGame(1, {'video': 'Gol.mp4', 'bg': 'tlo1.jpg'});
    expect(saved.intro, 'Gol.mp4');
    expect(saved.beat, 'beat1.mp3');
    expect(GameMedia.forGame(26, const {}).all, [
      'intro26.mp4',
      'tlo26.jpg',
      'gra_26.jpg',
      'beat26.mp3',
    ]);
  });

  test('Filmy AI rozpoznawane i sortowane po numerze', () {
    expect(aiClipNames(['ai10.mp4', 'bank.mp4', 'AI2.mp4', 'ai1.mp3']), [
      'AI2.mp4',
      'ai10.mp4',
    ]);
  });

  test('Wykres sumuje punkty po kolei', () {
    final line = Timeline.from(const [
      PlayedGame(winner: 1, pointsP1: 2, pointsP2: 0, category: 'a'),
      PlayedGame(winner: 2, pointsP1: 0, pointsP2: 5, category: 'a'),
      PlayedGame(winner: 1, pointsP1: 1, pointsP2: 0, category: 'b'),
    ]);
    expect(line.p1, [0, 2, 2, 3]);
    expect(line.p2, [0, 0, 5, 5]);
    expect(line.games, 3);
    expect(line.top, 5);
  });
}
