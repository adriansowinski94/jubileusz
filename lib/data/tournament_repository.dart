import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/awards.dart';
import '../domain/cards.dart';
import '../domain/draws.dart';
import '../domain/favorite.dart';
import '../domain/pace.dart';
import '../domain/pot.dart';
import '../domain/result_rules.dart';
import '../domain/scoring.dart';
import '../domain/simulation.dart';
import '../domain/standings.dart';
import '../domain/streak.dart';
import '../domain/timeline.dart';
import 'card_repository.dart';
import 'errors.dart';
import 'models.dart';

/// Gra wybrana w kreatorze.
class SetupGame {
  const SetupGame(this.gameId, this.favorite);

  final int gameId;
  final Favorite favorite;
}

/// Dane z kreatora turnieju.
class NewTournament {
  const NewTournament({
    required this.name,
    required this.year,
    required this.anniversaryNo,
    required this.player1Id,
    required this.player2Id,
    required this.color1Hex,
    required this.color2Hex,
    required this.entryFee,
    required this.rate,
    required this.games,
    required this.quotas,
    this.cardsMode = CardsMode.off,
    this.cardsPerPlayer = CardRules.defaultPerPlayer,
    this.isTest = false,
  });

  final String name;
  final int year;
  final int anniversaryNo;
  final String player1Id;
  final String player2Id;
  final String color1Hex;
  final String color2Hex;
  final double entryFee;
  final double rate;
  final List<SetupGame> games;
  final Map<int, int> quotas;
  final CardsMode cardsMode;
  final int cardsPerPlayer;
  final bool isTest;
}

/// Turniej razem z grami i wyliczoną tabelą.
class TournamentState {
  TournamentState(this.tournament, this.games)
    : standings = Standings.from([for (final g in games) ?g.played]);

  final Tournament tournament;
  final List<TournamentGame> games;
  final Standings standings;

  int get playedCount => games.where((g) => g.done).length;

  int get remaining => games.length - playedCount;

  bool get allPlayed => games.isNotEmpty && remaining == 0;

  TournamentGame? get next {
    for (final g in games) {
      if (!g.done) return g;
    }
    return null;
  }

  TournamentGame? gameById(String id) {
    for (final g in games) {
      if (g.id == id) return g;
    }
    return null;
  }

  /// Ostatnio rozegrana gra (do cofnięcia).
  TournamentGame? get lastPlayed {
    TournamentGame? last;
    for (final g in games) {
      final at = g.playedAt;
      if (!g.done || at == null) continue;
      if (last == null || at.isAfter(last.playedAt!)) last = g;
    }
    return last;
  }

  /// Rozegrane gry w kolejności grania (nie numerów).
  List<TournamentGame> get playedInOrder =>
      [
        for (final g in games)
          if (g.done && g.winner != null) g,
      ]..sort((a, b) {
        final at = a.playedAt;
        final bt = b.playedAt;
        if (at == null || bt == null) return a.orderNo.compareTo(b.orderNo);
        return at.compareTo(bt);
      });

  Streak get streak => Streak.of([for (final g in playedInOrder) ?g.winner]);

  Timeline get timeline =>
      Timeline.from([for (final g in playedInOrder) ?g.played]);

  List<EarnedAward> get awards => AwardRules.earned(
    played: [
      for (final g in playedInOrder)
        AwardGame(
          winner: g.winner ?? 1,
          points: g.pointsP1 + g.pointsP2,
          category: g.game.category?.name ?? 'Inne',
          favorite: g.favorite,
          jokerP1: g.jokerP1,
          jokerP2: g.jokerP2,
          shutout: g.isShutout,
          cardsBy: [
            for (final p in g.plays)
              if (!p.isReaction) p.player,
          ],
          stoppedBy: [
            for (final p in g.plays)
              if (p.isReaction) p.player,
          ],
        ),
    ],
    categories: {for (final g in games) g.game.category?.name ?? 'Inne'},
    halftimeAfter: Standings.halftimeAfter(games.length),
    finished: tournament.finished,
  );

  Pace pace(DateTime now) => Pace.from(
    startedAt: tournament.startedAt,
    playedAt: [for (final g in playedInOrder) ?g.playedAt],
    remaining: remaining,
    now: now,
  );

  /// Ruletka czeka od półmetka, dopóki jest w co grać.
  bool get halftimePending =>
      !tournament.halftimeDrawn &&
      remaining > 0 &&
      playedCount >= Standings.halftimeAfter(games.length);

  int jokersTotal(int player) =>
      tournament.baseJokers +
      (player == 1 ? tournament.bonusJokersP1 : tournament.bonusJokersP2);

  int jokersUsed(int player) => games.where((g) => g.jokerOf(player)).length;

  int jokersLeft(int player) =>
      max(0, jokersTotal(player) - jokersUsed(player));

  double get pot => PotRules.total(
    entryFee: tournament.entryFee,
    contributions: [
      for (final g in games)
        if (g.done) g.potContribution,
    ],
    boost: tournament.finalBoost,
  );
}

class TournamentRepository {
  const TournamentRepository(this._client);

  final SupabaseClient _client;

  static const _tournamentColumns =
      '*, player1:players!tournaments_player1_id_fkey(*), '
      'player2:players!tournaments_player2_id_fkey(*)';

  /// Ostatnio utworzony turniej albo null.
  Future<TournamentState?> fetchCurrent() async {
    final row = await _client
        .from('tournaments')
        .select(_tournamentColumns)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : _load(row);
  }

  /// Zakończone turnieje od najnowszego, bez próbnych.
  Future<List<TournamentState>> fetchHistory() async {
    final rows = await _client
        .from('tournaments')
        .select(_tournamentColumns)
        .eq('status', 'finished')
        .eq('is_test', false)
        .order('finished_at', ascending: false);
    return Future.wait(rows.map(_load));
  }

  Future<TournamentState> _load(Json row) async {
    final tournament = Tournament.fromJson(row);
    final games = await _client
        .from('tournament_games')
        .select('*, game:games(*, category:categories(*))')
        .eq('tournament_id', tournament.id)
        .order('order_no', ascending: true);
    final rows = await _client
        .from('card_plays')
        .select('*, card:cards(*)')
        .eq('tournament_id', tournament.id)
        .order('created_at', ascending: true);
    final plays = [for (final row in rows) CardPlay.fromJson(row)];
    return TournamentState(tournament, [
      for (final g in games)
        TournamentGame.fromJson(
          g,
          plays: [
            for (final p in plays)
              if (p.gameId == g['id']) p,
          ],
        ),
    ]);
  }

  Future<void> create(NewTournament t) async {
    final cards = CardRepository(_client);
    // Losujemy przed zapisem: za mała talia nie zostawi pustego turnieju.
    final hands = t.cardsMode == CardsMode.app
        ? CardDeck.deal(await cards.fetchCards(), t.cardsPerPlayer, Random())
        : null;
    final row = await _client
        .from('tournaments')
        .insert({
          'name': t.name,
          'year': t.year,
          'anniversary_no': t.anniversaryNo,
          'game_count': t.games.length,
          'category_quota': {
            for (final q in t.quotas.entries) '${q.key}': q.value,
          },
          'player1_id': t.player1Id,
          'player2_id': t.player2Id,
          'player1_color': t.color1Hex,
          'player2_color': t.color2Hex,
          'entry_fee': t.entryFee,
          'per_game_rate': t.rate,
          'base_jokers': ScoringRules.baseJokers,
          'cards_mode': t.cardsMode.name,
          'is_test': t.isTest,
          'status': 'active',
          'started_at': _now(),
        })
        .select('id')
        .single();
    final id = row['id'] as String;
    try {
      await _client.from('tournament_games').insert([
        for (final (index, g) in t.games.indexed)
          _gameRow(id, g.gameId, index + 1, g.favorite),
      ]);
      if (hands != null) {
        await cards.addToHand(id, 1, hands.$1);
        await cards.addToHand(id, 2, hands.$2);
      }
    } catch (_) {
      // Bez gier turniej jest bezużyteczny – nie zostawiamy połówki.
      await _client.from('tournaments').delete().eq('id', id);
      rethrow;
    }
    await log(id, 'tournament_created', {'games': t.games.length});
  }

  Future<void> delete(String id) async {
    final rows = await _client
        .from('tournaments')
        .delete()
        .eq('id', id)
        .select('id');
    if (rows.isEmpty) throw const AppException('Nie udało się usunąć.');
  }

  /// Zgłasza albo wycofuje Jokera. W rozegranej grze od razu przelicza punkty.
  Future<void> setJoker(TournamentGame game, int player, bool value) async {
    final jokerP1 = player == 1 ? value : game.jokerP1;
    final jokerP2 = player == 2 ? value : game.jokerP2;
    final winner = game.winner;
    final points = !game.done || winner == null
        ? null
        : ScoringRules.points(
            winner: winner,
            weight: game.game.weight,
            favorite: game.favorite,
            jokerP1: jokerP1,
            jokerP2: jokerP2,
          );
    await _updateGame(game.id, {
      'joker_p1': jokerP1,
      'joker_p2': jokerP2,
      if (points != null) ...{
        'points_p1': points.p1,
        'points_p2': points.p2,
        'bonuses': points.bonuses,
      },
    });
    if (points != null) await syncStatus();
  }

  Future<void> saveDraw(TournamentGame game, DrawResult result) =>
      _updateGame(game.id, {'draw_result': result.toJson()});

  /// Zapisuje wynik gry (także poprawkę) i przelicza punkty oraz pulę.
  Future<void> saveResult({
    required Tournament tournament,
    required TournamentGame game,
    required ResultCheck result,
    List<SubScore> subScores = const [],
  }) async {
    final winner = result.winner;
    if (winner == null) throw const AppException('Brak zwycięzcy.');
    final points = ScoringRules.points(
      winner: winner,
      weight: game.game.weight,
      favorite: game.favorite,
      jokerP1: game.jokerP1,
      jokerP2: game.jokerP2,
    );
    await _updateGame(game.id, {
      'status': 'done',
      'score_p1': result.score1,
      'score_p2': result.score2,
      'sub_scores': subScores.isEmpty
          ? null
          : [for (final s in subScores) s.toJson()],
      'winner': winner,
      'points_p1': points.p1,
      'points_p2': points.p2,
      'bonuses': points.bonuses,
      'pot_contribution': PotRules.contribution(
        rate: tournament.rate,
        favorite: game.favorite,
        winner: winner,
        multiplier: CardRules.potMultiplier(game.plays),
      ),
      'played_at': game.playedAt?.toUtc().toIso8601String() ?? _now(),
    });
    await syncStatus();
    await log(tournament.id, 'result_saved', {
      'game': game.game.name,
      'winner': winner,
      'points': [points.p1, points.p2],
    });
  }

  /// Próbny turniej: losuje wyniki następnych [count] gier.
  Future<void> simulate(int count, Random random) async {
    for (var i = 0; i < count; i++) {
      final state = await fetchCurrent();
      final game = state?.next;
      if (state == null || game == null) return;
      if (!state.tournament.isTest) {
        throw const AppException('Symulacja działa tylko w próbnym turnieju.');
      }
      if (count > 1 && state.halftimePending) {
        await saveHalftime(state.tournament, HalftimePrize.draw(random));
      }
      final (result, subScores) = Simulation.play(
        type: game.game.scoreType,
        target: game.game.scoreTarget,
        components: game.game.components,
        favorite: game.favorite,
        random: random,
      );
      await saveResult(
        tournament: state.tournament,
        game: game,
        result: result,
        subScores: subScores,
      );
    }
  }

  /// Cofa wynik gry i oddaje zgłoszone w niej Jokery.
  Future<void> undo(Tournament tournament, TournamentGame game) async {
    await _updateGame(game.id, {
      'status': 'pending',
      'score_p1': null,
      'score_p2': null,
      'sub_scores': null,
      'winner': null,
      'joker_p1': false,
      'joker_p2': false,
      'points_p1': 0,
      'points_p2': 0,
      'bonuses': <String>[],
      'pot_contribution': 0,
      'played_at': null,
    });
    await syncStatus();
    await log(tournament.id, 'result_undone', {'game': game.game.name});
  }

  Future<void> saveHalftime(Tournament t, HalftimePrize prize) async {
    await _updateTournament(t.id, {
      'halftime_bonus_drawn': true,
      'halftime_bonus_result': prize.name,
      'bonus_jokers_p1': t.bonusJokersP1 + prize.jokersP1,
      'bonus_jokers_p2': t.bonusJokersP2 + prize.jokersP2,
    });
    await log(t.id, 'halftime_drawn', {'prize': prize.name});
  }

  Future<void> setFinalBoost(Tournament t, double boost) =>
      _updateTournament(t.id, {'final_boost': PotRules.round2(boost)});

  /// Dogrywka turnieju: dokłada wylosowaną grę spoza turnieju.
  Future<Game> addTieBreak(
    TournamentState state,
    List<Game> pool,
    Random random,
  ) async {
    final used = {for (final g in state.games) g.game.id};
    final free = [
      for (final g in pool)
        if (g.active && !used.contains(g.id)) g,
    ];
    if (free.isEmpty) {
      throw const AppException(
        'W puli nie ma już wolnych gier. Wskażcie mistrza ręcznie.',
      );
    }
    final game = free[random.nextInt(free.length)];
    var lastOrder = 0;
    for (final g in state.games) {
      lastOrder = max(lastOrder, g.orderNo);
    }
    await _client
        .from('tournament_games')
        .insert(
          _gameRow(state.tournament.id, game.id, lastOrder + 1, game.favorite),
        );
    await log(state.tournament.id, 'tie_break_added', {'game': game.name});
    return game;
  }

  Future<void> setChampion(Tournament t, int player) =>
      _updateTournament(t.id, {
        'status': 'finished',
        'winner_id': player == 1 ? t.player1.id : t.player2.id,
        'finished_at': _now(),
      });

  /// Kończy turniej po ostatniej grze albo wznawia go po cofnięciu wyniku.
  Future<void> syncStatus() async {
    final state = await fetchCurrent();
    if (state == null) return;
    final t = state.tournament;
    final leader = state.standings.leader;
    if (state.allPlayed && leader != 0) {
      if (!t.finished || t.winnerSide != leader) await setChampion(t, leader);
    } else if (t.finished) {
      await _updateTournament(t.id, {
        'status': 'active',
        'winner_id': null,
        'finished_at': null,
      });
    }
  }

  /// Dziennik zdarzeń. Błąd logu nigdy nie przerywa gry.
  Future<void> log(String tournamentId, String type, Json payload) async {
    try {
      await _client.from('event_log').insert({
        'tournament_id': tournamentId,
        'type': type,
        'payload': payload,
      });
    } catch (_) {
      // Celowo pomijamy.
    }
  }

  Json _gameRow(String tournamentId, int gameId, int order, Favorite f) => {
    'tournament_id': tournamentId,
    'game_id': gameId,
    'order_no': order,
    'favorite': f.value,
    'odds_p1': f.oddsP1,
    'odds_p2': f.oddsP2,
  };

  Future<void> _updateGame(String id, Json values) =>
      _update('tournament_games', id, values);

  Future<void> _updateTournament(String id, Json values) =>
      _update('tournaments', id, values);

  /// Bez uprawnień baza nie zgłasza błędu, tylko nie zmienia wiersza –
  /// dlatego sprawdzamy, czy coś wróciło.
  Future<void> _update(String table, String id, Json values) async {
    final rows = await _client
        .from(table)
        .update(values)
        .eq('id', id)
        .select('id');
    if (rows.isEmpty) {
      throw const AppException(
        'Nic nie zapisano. Zaloguj się kontem turnieju i spróbuj ponownie.',
      );
    }
  }

  static String _now() => DateTime.now().toUtc().toIso8601String();
}
