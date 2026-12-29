import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/domain/awards.dart';
import 'package:jubileusz/domain/favorite.dart';

AwardGame _game(
  int winner, {
  int points = 2,
  String category = 'a',
  Favorite favorite = Favorite.even,
  bool jokerP1 = false,
  List<int> cardsBy = const [],
  List<int> stoppedBy = const [],
  bool shutout = false,
}) => AwardGame(
  winner: winner,
  points: points,
  category: category,
  favorite: favorite,
  jokerP1: jokerP1,
  cardsBy: cardsBy,
  stoppedBy: stoppedBy,
  shutout: shutout,
);

Set<Award> _of(
  int player,
  List<AwardGame> played, {
  Set<String> categories = const {'a'},
  int halftimeAfter = 13,
  bool finished = false,
}) => {
  for (final a in AwardRules.earned(
    played: played,
    categories: categories,
    halftimeAfter: halftimeAfter,
    finished: finished,
  ))
    if (a.player == player) a.award,
};

void main() {
  test('Bez gier nie ma odznak', () {
    expect(_of(1, []), isEmpty);
    expect(_of(2, []), isEmpty);
  });

  test('Pierwsza krew i serie', () {
    expect(_of(1, [_game(1)]), {Award.firstBlood});
    final run = [_game(2), for (var i = 0; i < 5; i++) _game(1)];
    expect(_of(1, run), containsAll([Award.hatTrick, Award.onFire]));
    expect(_of(2, run), {Award.firstBlood});
  });

  test('Pokonani faworyci', () {
    final light = [
      for (var i = 0; i < 3; i++) _game(1, favorite: Favorite.p2Light),
    ];
    expect(_of(1, light), contains(Award.giantSlayer));
    expect(_of(1, light), isNot(contains(Award.goliath)));
    expect(
      _of(1, [_game(1, favorite: Favorite.p2Strong)]),
      contains(Award.goliath),
    );
    expect(
      _of(1, [_game(1, favorite: Favorite.p1Strong)]),
      isNot(contains(Award.goliath)),
    );
  });

  test('Jokery trafione i przegrane', () {
    final hit = [_game(1, jokerP1: true), _game(1, jokerP1: true)];
    expect(_of(1, hit), contains(Award.sniper));
    final missed = [_game(2, jokerP1: true), _game(2, jokerP1: true)];
    expect(_of(1, missed), {Award.misfire});
    expect(_of(2, missed), isNot(contains(Award.sniper)));
  });

  test('Komplet kategorii wymaga wszystkich', () {
    final games = [_game(1), _game(1, category: 'b'), _game(1, category: 'c')];
    expect(
      _of(1, games, categories: {'a', 'b', 'c'}),
      contains(Award.collector),
    );
    expect(
      _of(1, games, categories: {'a', 'b', 'c', 'd'}),
      isNot(contains(Award.collector)),
    );
  });

  test('Powrót po stracie 5 punktów', () {
    final games = [
      _game(2, points: 5),
      _game(1, points: 3),
      _game(1, points: 3),
    ];
    expect(_of(1, games), contains(Award.comeback));
    expect(_of(1, games.take(2).toList()), isNot(contains(Award.comeback)));
    expect(_of(2, games), isNot(contains(Award.comeback)));
  });

  test('Półmetek i ostatnie słowo', () {
    final games = [_game(1), _game(1), _game(2, points: 8)];
    expect(_of(1, games, halftimeAfter: 2), contains(Award.halftimeKing));
    expect(
      _of(2, games, halftimeAfter: 2),
      isNot(contains(Award.halftimeKing)),
    );
    expect(_of(2, games, finished: true), contains(Award.lastWord));
    expect(_of(2, games), isNot(contains(Award.lastWord)));
    expect(_of(2, games), contains(Award.jackpot));
  });

  test('Karty i wygrana do zera', () {
    final games = [
      for (var i = 0; i < 3; i++) _game(2, cardsBy: const [1]),
      _game(1, stoppedBy: const [2], shutout: true),
    ];
    expect(_of(1, games), {Award.cardShark, Award.shutout});
    expect(_of(2, games), contains(Award.reflexes));
  });
}
