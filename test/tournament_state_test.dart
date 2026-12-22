import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/core/config.dart';
import 'package:jubileusz/data/models.dart';
import 'package:jubileusz/data/tournament_repository.dart';
import 'package:jubileusz/domain/favorite.dart';

/// Wiersze w takim kształcie, w jakim oddaje je baza.
Json _tournamentRow({bool drawn = false}) => {
  'id': 't1',
  'name': '26 lat',
  'player1': <String, dynamic>{'id': 'a', 'name': 'Asinho', 'color': '#2D8CFF'},
  'player2': <String, dynamic>{'id': 'k', 'name': 'Kokog', 'color': '#39FF14'},
  'player1_color': '#2D8CFF',
  'player2_color': '#39FF14',
  'entry_fee': 5,
  'per_game_rate': 0.2,
  'final_boost': 1.5,
  'base_jokers': 3,
  'bonus_jokers_p1': 1,
  'bonus_jokers_p2': 0,
  'halftime_bonus_drawn': drawn,
  'status': 'active',
  'winner_id': null,
};

Json _gameRow(int no, {bool done = false, bool joker = false}) => {
  'id': 'g$no',
  'order_no': no,
  'favorite': -2,
  'status': done ? 'done' : 'pending',
  'winner': done ? 2 : null,
  'score_p1': done ? 1 : null,
  'score_p2': done ? 5 : null,
  'joker_p1': joker,
  'joker_p2': false,
  'points_p1': 0,
  'points_p2': done ? 3 : 0,
  'bonuses': done ? <dynamic>['underdog'] : <dynamic>[],
  'pot_contribution': done ? 0.6 : 0,
  'draw_result': <String, dynamic>{},
  'played_at': done ? '2027-01-30T1$no:00:00Z' : null,
  'game': <String, dynamic>{
    'id': no,
    'name': 'OLIMPIADA: Pekin, Londyn',
    'category_id': 3,
    'kind': 'group',
    'components': <dynamic>['Pekin', 'Londyn'],
    'weight': 3,
    'score_type': 'aggregate',
    'category': <String, dynamic>{'id': 3, 'name': 'Sport', 'icon': 'sports'},
  },
};

TournamentState _state(List<Json> games, {bool drawn = false}) =>
    TournamentState(Tournament.fromJson(_tournamentRow(drawn: drawn)), [
      for (final g in games) TournamentGame.fromJson(g),
    ]);

void main() {
  test('Odczyt z bazy: gra, faworyt, kategoria', () {
    final game = TournamentGame.fromJson(_gameRow(1, done: true));
    expect(game.favorite, Favorite.p1Strong);
    expect(game.game.shortName, 'OLIMPIADA');
    expect(game.game.components, ['Pekin', 'Londyn']);
    expect(game.game.category?.name, 'Sport');
    expect(game.scoreLabel, '1:5');
  });

  test('Punkty, Jokery, pula i ostatnia gra', () {
    final state = _state([
      _gameRow(1, done: true, joker: true),
      _gameRow(2, done: true),
      _gameRow(3),
      _gameRow(4),
    ]);
    expect(state.standings.p2, 6);
    expect(state.standings.leader, 2);
    expect(state.jokersTotal(1), 4);
    expect(state.jokersLeft(1), 3);
    expect(state.jokersLeft(2), 3);
    expect(state.pot, closeTo((10 + 1.2) * 1.5, 0.001));
    expect(state.lastPlayed?.id, 'g2');
    expect(state.next?.id, 'g3');
  });

  test('Ruletka czeka od półmetka do losowania', () {
    final before = _state([_gameRow(1, done: true), _gameRow(2), _gameRow(3)]);
    expect(before.halftimePending, isFalse);
    final half = [
      _gameRow(1, done: true),
      _gameRow(2, done: true),
      _gameRow(3),
    ];
    expect(_state(half).halftimePending, isTrue);
    expect(_state(half, drawn: true).halftimePending, isFalse);
  });

  test('Wersja w apce zgadza się z pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: ${AppConfig.version}+'));
  });
}
