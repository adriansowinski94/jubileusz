import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/tournament_repository.dart';
import '../domain/csv.dart';
import '../domain/favorite.dart';
import 'save_file.dart';

/// Zapisuje wszystkie gry turnieju do pliku CSV (Excel).
Future<bool> saveTournamentCsv(TournamentState state) => saveFile(
  name:
      'turniej_${state.tournament.startedAt?.year ?? DateTime.now().year}.csv',
  extension: 'csv',
  mimeType: 'text/csv',
  content: () async => utf8.encode(tournamentCsv(state)),
);

@visibleForTesting
String tournamentCsv(TournamentState state) {
  final t = state.tournament;
  final a = t.player1.name;
  final b = t.player2.name;
  return buildCsv([
    [
      'Nr',
      'Gra',
      'Kategoria',
      'Waga',
      'Faworyt',
      'Zwycięzca',
      'Wynik $a',
      'Wynik $b',
      'Punkty $a',
      'Punkty $b',
      'Joker $a',
      'Joker $b',
      'Karty',
      'Do puli (zł)',
      'Godzina',
    ],
    for (final g in state.games)
      [
        g.orderNo,
        g.game.name,
        g.game.category?.name,
        g.game.weight,
        g.favorite == Favorite.even ? '' : g.favorite.label(a, b),
        if (g.winner case final winner? when g.done) t.nameOf(winner) else '',
        g.score1,
        g.score2,
        if (g.done) g.pointsP1 else '',
        if (g.done) g.pointsP2 else '',
        g.jokerP1 ? 'tak' : '',
        g.jokerP2 ? 'tak' : '',
        [
          for (final p in g.plays) '${t.nameOf(p.player)}: ${p.card.name}',
        ].join(', '),
        if (g.done) g.potContribution else '',
        g.playedAt?.toLocal().toString().substring(0, 16),
      ],
    [],
    [
      '',
      'Razem',
      '',
      '',
      '',
      '',
      '',
      '',
      state.standings.p1,
      state.standings.p2,
    ],
    ['', 'Pula (zł)', '', '', '', '', '', '', state.pot],
  ]);
}
