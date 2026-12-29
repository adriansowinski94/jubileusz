import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/card_repository.dart';
import '../data/errors.dart';
import '../data/models.dart';
import '../data/supabase_providers.dart';
import '../data/tournament_repository.dart';
import '../domain/cards.dart';
import 'auth_providers.dart';
import 'tournament_controller.dart';

/// Zagrywanie kart na urządzeniu z kontem turnieju. Pilnuje też czasu na
/// odpowiedź: po nim karta zaczyna działać.
class CardTable {
  CardTable(this._ref);

  final Ref _ref;
  final _random = Random();
  final Map<String, Timer> _timers = {};

  CardRepository get _cards => _ref.read(cardRepositoryProvider);

  /// Zagrywa kartę albo odpowiedź i odświeża turniej.
  Future<void> play({
    required String gameId,
    required int player,
    required SpecialCard card,
    String? choice,
  }) => _change((state) async {
    final game = _game(state, gameId);
    if (card.isReaction) {
      await _cards.react(
        state: state,
        game: game,
        player: player,
        card: card,
        random: _random,
      );
    } else {
      await _cards.play(
        state: state,
        game: game,
        player: player,
        card: card,
        choice: choice,
      );
    }
  });

  Future<void> remove(CardPlay play) =>
      _change((state) => _cards.remove(state, play));

  /// Ustawia odliczanie dla nowych zagrań i sprząta zakończone.
  void watch(TournamentState? state) {
    final pending = {
      if (state != null)
        for (final g in state.games)
          for (final p in g.plays)
            if (p.isPending) p.id: g.id,
    };
    _timers.removeWhere((id, timer) {
      if (pending.containsKey(id)) return false;
      timer.cancel();
      return true;
    });
    for (final MapEntry(key: id, value: gameId) in pending.entries) {
      _timers[id] ??= Timer(
        CardRules.reactionWindow,
        () => unawaited(_activate(gameId, id)),
      );
    }
  }

  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }

  Future<void> _activate(String gameId, String playId) async {
    try {
      await _change((state) async {
        final game = _game(state, gameId);
        for (final p in game.plays) {
          if (p.id != playId || !p.isPending) continue;
          await _cards.activate(
            state: state,
            game: game,
            play: p,
            random: _random,
          );
        }
      });
    } catch (_) {
      // Brak sieci: spróbujemy przy następnym odświeżeniu turnieju.
      _timers.remove(playId);
    }
  }

  TournamentGame _game(TournamentState state, String id) {
    final game = state.gameById(id);
    if (game == null) throw const AppException('Nie ma już tej gry.');
    return game;
  }

  /// Działa na świeżym stanie z bazy, bo drugi gracz mógł coś zagrać.
  Future<void> _change(
    Future<void> Function(TournamentState state) action,
  ) async {
    final tournament = _ref.read(tournamentProvider.notifier);
    await tournament.run((repository) async {
      final state = await repository.fetchCurrent();
      if (state == null) throw const AppException('Nie ma turnieju.');
      await action(state);
    });
  }
}

final cardTableProvider = Provider<CardTable>((ref) {
  final table = CardTable(ref);
  ref.onDispose(table.dispose);
  if (ref.watch(isHostProvider)) {
    ref.listen(
      tournamentProvider,
      (_, next) => table.watch(next.value),
      fireImmediately: true,
    );
  }
  return table;
});
