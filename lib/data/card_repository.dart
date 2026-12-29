import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/cards.dart';
import 'errors.dart';
import 'models.dart';
import 'tournament_repository.dart';

/// Karty specjalne: talia, tajne ręce i zagrania.
class CardRepository {
  const CardRepository(this._client);

  final SupabaseClient _client;

  Future<List<SpecialCard>> fetchCards() async {
    final rows = await _client
        .from('cards')
        .select()
        .order('id', ascending: true);
    return [for (final row in rows) SpecialCard.fromJson(row)];
  }

  /// Dodaje kartę (id = 0) albo zapisuje zmiany. Efekt zostaje, jaki był.
  Future<void> saveCard(SpecialCard card) async {
    final row = {
      'name': card.name,
      'description': card.description,
      'copies': card.copies,
      'active': card.active,
    };
    if (card.id == 0) {
      await _client.from('cards').insert(row);
      return;
    }
    final rows = await _client
        .from('cards')
        .update(row)
        .eq('id', card.id)
        .select('id');
    if (rows.isEmpty) throw const AppException(_denied);
  }

  /// Karty na rękach obu graczy. Widzi je tylko konto turnieju.
  Future<List<HandCard>> fetchHands(String tournamentId) async {
    final rows = await _client
        .from('card_hands')
        .select()
        .eq('tournament_id', tournamentId)
        .order('created_at', ascending: true);
    return [for (final row in rows) HandCard.fromJson(row)];
  }

  Future<void> addToHand(
    String tournamentId,
    int player,
    List<int> cardIds,
  ) async {
    if (cardIds.isEmpty) return;
    await _client.from('card_hands').insert([
      for (final id in cardIds)
        {'tournament_id': tournamentId, 'player': player, 'card_id': id},
    ]);
  }

  /// Zagrywa zwykłą kartę. Rywal ma chwilę na odpowiedź.
  Future<void> play({
    required TournamentState state,
    required TournamentGame game,
    required int player,
    required SpecialCard card,
    String? choice,
  }) async {
    _check(game, card, player, choice);
    final hand = await _takeFromHand(state, player, card);
    try {
      await _client.from('card_plays').insert({
        'tournament_id': state.tournament.id,
        'tournament_game_id': game.id,
        'player': player,
        'card_id': card.id,
        'kind': 'action',
        'choice': choice,
      });
    } catch (error) {
      await _returnToHand(hand);
      if (error is PostgrestException && error.code == '23505') {
        throw const AppException('W tej grze zagrałeś już kartę.');
      }
      rethrow;
    }
  }

  /// Odpowiada Tarczą albo Lustrem na świeżo zagraną kartę rywala.
  Future<void> react({
    required TournamentState state,
    required TournamentGame game,
    required int player,
    required SpecialCard card,
    required Random random,
  }) async {
    _check(game, card, player, null);
    final target = CardRules.pendingFor(player, game.plays);
    if (target == null) throw const AppException(_tooLate);
    final hand = await _takeFromHand(state, player, card);
    final status = card.effect == CardEffect.reflect
        ? PlayStatus.reflected
        : PlayStatus.blocked;
    final CardPlay? settled;
    try {
      settled = await _settle(target, status);
    } catch (_) {
      await _returnToHand(hand);
      rethrow;
    }
    if (settled == null) {
      await _returnToHand(hand);
      throw const AppException(_tooLate);
    }
    await _client.from('card_plays').insert({
      'tournament_id': state.tournament.id,
      'tournament_game_id': game.id,
      'player': player,
      'card_id': card.id,
      'kind': 'reaction',
      'status': 'active',
      'target_id': target.id,
    });
    if (settled.works) await _apply(state, game, settled, random);
  }

  /// Minął czas na odpowiedź: karta zaczyna działać. Gdy kilka urządzeń
  /// zrobi to naraz, efekt wykona tylko jedno.
  Future<void> activate({
    required TournamentState state,
    required TournamentGame game,
    required CardPlay play,
    required Random random,
  }) async {
    final settled = await _settle(play, PlayStatus.active);
    if (settled != null) await _apply(state, game, settled, random);
  }

  /// Cofa zagranie (pomyłka) i oddaje kartę graczowi.
  Future<void> remove(TournamentState state, CardPlay play) async {
    final rows = await _client
        .from('card_plays')
        .delete()
        .eq('id', play.id)
        .select('id');
    if (rows.isEmpty) throw const AppException(_denied);
    if (state.tournament.cardsMode != CardsMode.app) return;
    for (final h in await fetchHands(state.tournament.id)) {
      if (h.used && h.player == play.player && h.cardId == play.card.id) {
        await _returnToHand(h);
        return;
      }
    }
  }

  static const _tooLate = 'Za późno – karta rywala już działa.';
  static const _denied =
      'Nic nie zapisano. Zaloguj się kontem turnieju i spróbuj ponownie.';

  void _check(
    TournamentGame game,
    SpecialCard card,
    int player,
    String? choice,
  ) {
    if (game.done) throw const AppException('Ta gra jest już rozegrana.');
    final problem = CardRules.problem(
      card: card,
      player: player,
      drawType: game.game.drawType,
      draw: game.draw,
      plays: game.plays,
      choice: choice,
    );
    if (problem != null) throw AppException(problem);
  }

  /// Zmienia stan zagrania, o ile nadal czeka. Null = ktoś był szybszy.
  Future<CardPlay?> _settle(CardPlay play, PlayStatus status) async {
    final rows = await _client
        .from('card_plays')
        .update({'status': status.name})
        .eq('id', play.id)
        .eq('status', PlayStatus.pending.name)
        .select('id');
    if (rows.isEmpty) return null;
    return CardPlay(
      id: play.id,
      gameId: play.gameId,
      player: play.player,
      card: play.card,
      choice: play.choice,
      status: status,
    );
  }

  /// Przy kartkach papierowych apka nie wie, co kto ma – ufa graczom.
  Future<HandCard?> _takeFromHand(
    TournamentState state,
    int player,
    SpecialCard card,
  ) async {
    if (state.tournament.cardsMode != CardsMode.app) return null;
    for (final h in await fetchHands(state.tournament.id)) {
      if (h.used || h.player != player || h.cardId != card.id) continue;
      final rows = await _client
          .from('card_hands')
          .update({'used_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', h.id)
          .select('id');
      if (rows.isEmpty) throw const AppException(_denied);
      return h;
    }
    throw const AppException('Nie masz tej karty.');
  }

  Future<void> _returnToHand(HandCard? card) async {
    if (card == null) return;
    await _client
        .from('card_hands')
        .update({'used_at': null})
        .eq('id', card.id);
  }

  Future<void> _apply(
    TournamentState state,
    TournamentGame game,
    CardPlay play,
    Random random,
  ) async {
    final draw = CardRules.changeDraw(
      play: play,
      drawType: game.game.drawType,
      draw: game.draw,
      pool: game.game.drawPool,
      random: random,
    );
    if (draw != null) {
      await _client
          .from('tournament_games')
          .update({'draw_result': draw.toJson()})
          .eq('id', game.id);
      return;
    }
    if (state.tournament.cardsMode != CardsMode.app) return;
    final player = play.beneficiary;
    final id = state.tournament.id;
    switch (play.card.effect) {
      case CardEffect.peek || CardEffect.steal:
        final steal = play.card.effect == CardEffect.steal;
        final rival = [
          for (final h in await fetchHands(id))
            if (!h.used && h.player != player && (steal || !h.seen)) h,
        ];
        if (rival.isEmpty) return;
        final picked = rival[random.nextInt(rival.length)];
        await _client
            .from('card_hands')
            .update(steal ? {'player': player, 'seen': false} : {'seen': true})
            .eq('id', picked.id);
      case CardEffect.drawTwo:
        final hands = await fetchHands(id);
        final more = CardDeck.drawMore(
          cards: await fetchCards(),
          dealt: [for (final h in hands) h.cardId],
          count: 2,
          random: random,
        );
        await addToHand(id, player, more);
      case _:
        break;
    }
  }
}
