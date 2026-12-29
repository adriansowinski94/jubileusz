import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/domain/cards.dart';
import 'package:jubileusz/domain/draws.dart';
import 'package:jubileusz/domain/favorite.dart';
import 'package:jubileusz/domain/game_picker.dart';
import 'package:jubileusz/domain/pot.dart';

SpecialCard _card(int id, {CardEffect? effect, int copies = 1}) => SpecialCard(
  id: id,
  name: 'Karta $id',
  description: '',
  effect: effect,
  isReaction: effect == CardEffect.block || effect == CardEffect.reflect,
  copies: copies,
);

CardPlay _play(
  int player, {
  CardEffect? effect,
  PlayStatus status = PlayStatus.pending,
  String? choice,
}) => CardPlay(
  id: 'p$player',
  gameId: 'g',
  player: player,
  card: _card(player, effect: effect),
  status: status,
  choice: choice,
);

String? _problem(
  CardEffect? effect, {
  int player = 1,
  DrawType? type,
  DrawResult draw = const DrawResult(),
  List<CardPlay> plays = const [],
  String? choice,
}) => CardRules.problem(
  card: _card(9, effect: effect),
  player: player,
  drawType: type,
  draw: draw,
  plays: plays,
  choice: choice,
);

void main() {
  const teams = DrawResult(p1: 'A', p2: 'B', rerollP1: true);

  test('Zwykła karta: jedna na gracza w grze', () {
    expect(_problem(null), isNull);
    final used = [_play(1, status: PlayStatus.active)];
    expect(_problem(null, plays: used), isNotNull);
    expect(_problem(null, player: 2, plays: used), isNull);
  });

  test('Nie można zagrać, gdy karta rywala czeka na odpowiedź', () {
    expect(_problem(null, player: 2, plays: [_play(1)]), isNotNull);
  });

  test('Tarcza działa tylko na czekającą kartę rywala', () {
    expect(_problem(CardEffect.block), isNotNull);
    expect(_problem(CardEffect.block, player: 2, plays: [_play(1)]), isNull);
    expect(_problem(CardEffect.block, plays: [_play(1)]), isNotNull);
    final late = [_play(1, status: PlayStatus.active)];
    expect(_problem(CardEffect.block, player: 2, plays: late), isNotNull);
    // Tarcza nie liczy się do limitu jednej karty.
    final both = [_play(2, status: PlayStatus.active), _play(1)];
    expect(_problem(CardEffect.block, player: 2, plays: both), isNull);
  });

  test('Karty losowania wymagają losowania', () {
    expect(_problem(CardEffect.redraw), isNotNull);
    expect(_problem(CardEffect.redraw, type: DrawType.general), isNotNull);
    expect(_problem(CardEffect.redraw, type: DrawType.teamsFixed), isNotNull);
    expect(
      _problem(CardEffect.redraw, type: DrawType.teamsFixed, draw: teams),
      isNull,
    );
    expect(
      _problem(CardEffect.swap, type: DrawType.vsAssign, draw: teams),
      isNull,
    );
    expect(
      _problem(
        CardEffect.swap,
        type: DrawType.teamsReroll,
        draw: const DrawResult(p1: 'A'),
      ),
      isNotNull,
    );
    expect(_problem(CardEffect.pick, type: DrawType.teamsReroll), isNotNull);
    expect(
      _problem(CardEffect.pick, type: DrawType.teamsReroll, choice: 'C'),
      isNull,
    );
  });

  DrawResult? change(CardPlay play) => CardRules.changeDraw(
    play: play,
    drawType: DrawType.teamsReroll,
    draw: teams,
    pool: const ['A', 'B', 'C'],
    random: Random(1),
  );

  test('Zamiana, Selekcjoner i Nowe losowanie zmieniają drużyny', () {
    final swapped = change(_play(1, effect: CardEffect.swap));
    expect([swapped?.p1, swapped?.p2], ['B', 'A']);
    expect(swapped?.rerollP1, isTrue);

    final picked = change(_play(1, effect: CardEffect.pick, choice: 'C'));
    expect([picked?.p1, picked?.p2], ['A', 'C']);

    final redrawn = change(_play(2, effect: CardEffect.redraw));
    expect([redrawn?.p1, redrawn?.p2], ['A', 'C']);
    expect(change(_play(1, effect: CardEffect.doublePot)), isNull);
  });

  test('Lustro odwraca kartę na korzyść rywala', () {
    final play = _play(
      1,
      effect: CardEffect.pick,
      choice: 'C',
      status: PlayStatus.reflected,
    );
    expect(play.beneficiary, 2);
    final draw = change(play);
    expect([draw?.p1, draw?.p2], ['C', 'B']);
  });

  test('Podwójna stawka liczy się tylko, gdy karta działa', () {
    double pot(PlayStatus status) => CardRules.potMultiplier([
      _play(1, effect: CardEffect.doublePot, status: status),
    ]);
    expect(pot(PlayStatus.active), 2);
    expect(pot(PlayStatus.reflected), 2);
    expect(pot(PlayStatus.blocked), 1);
    expect(pot(PlayStatus.pending), 1);
    expect(
      PotRules.contribution(
        rate: 0.2,
        favorite: Favorite.even,
        winner: 1,
        multiplier: 2,
      ),
      closeTo(0.74, 0.001),
    );
  });

  test('Rozdanie nie przekracza liczby sztuk', () {
    final cards = [for (var i = 1; i <= 7; i++) _card(i), _card(8, copies: 2)];
    for (var seed = 0; seed < 20; seed++) {
      final (a, b) = CardDeck.deal(cards, 4, Random(seed));
      expect(a, hasLength(4));
      expect(b, hasLength(4));
      final all = [...a, ...b];
      expect(all.where((id) => id != 8).toSet().length, greaterThan(5));
      expect(all.where((id) => id == 8).length, lessThanOrEqualTo(2));
    }
    expect(
      () => CardDeck.deal(cards, 5, Random(1)),
      throwsA(isA<PickException>()),
    );
  });

  test('Dobierka bierze tylko z tego, co zostało w talii', () {
    final cards = [_card(1), _card(2, copies: 2), _card(3)];
    final more = CardDeck.drawMore(
      cards: cards,
      dealt: [1, 2],
      count: 5,
      random: Random(3),
    );
    expect(more..sort(), [2, 3]);
  });
}
