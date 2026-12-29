import 'dart:math';

import 'draws.dart';
import 'game_picker.dart';

/// Skąd gracze mają karty (kolumna `cards_mode`).
enum CardsMode {
  off('Bez kart'),
  app('Losuje apka'),
  paper('Papierowe kartki');

  const CardsMode(this.label);

  final String label;

  static CardsMode fromName(String? name) {
    for (final m in values) {
      if (m.name == name) return m;
    }
    return off;
  }
}

/// Efekt, który wykonuje sama apka (kolumna `effect`).
enum CardEffect {
  redraw('redraw'),
  swap('swap'),
  pick('pick'),
  doublePot('double_pot'),
  peek('peek'),
  steal('steal'),
  drawTwo('draw_two'),
  block('block'),
  reflect('reflect');

  const CardEffect(this.id);

  final String id;

  static CardEffect? fromId(String? id) {
    for (final e in values) {
      if (e.id == id) return e;
    }
    return null;
  }
}

class SpecialCard {
  const SpecialCard({
    required this.id,
    required this.name,
    required this.description,
    this.isReaction = false,
    this.effect,
    this.copies = 1,
    this.active = true,
  });

  factory SpecialCard.fromJson(Map<String, dynamic> json) => SpecialCard(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String? ?? '',
    description: json['description'] as String? ?? '',
    isReaction: json['kind'] == 'reaction',
    effect: CardEffect.fromId(json['effect'] as String?),
    copies: (json['copies'] as num?)?.toInt() ?? 1,
    active: json['active'] as bool? ?? true,
  );

  final int id;
  final String name;
  final String description;

  /// Odpowiedź na kartę rywala (Tarcza, Lustro).
  final bool isReaction;
  final CardEffect? effect;

  /// Ile sztuk jest w talii.
  final int copies;
  final bool active;
}

/// Karta na ręku gracza.
class HandCard {
  const HandCard({
    required this.id,
    required this.player,
    required this.cardId,
    this.used = false,
    this.seen = false,
  });

  factory HandCard.fromJson(Map<String, dynamic> json) => HandCard(
    id: json['id'] as String,
    player: (json['player'] as num).toInt(),
    cardId: (json['card_id'] as num).toInt(),
    used: json['used_at'] != null,
    seen: json['seen'] as bool? ?? false,
  );

  final String id;
  final int player;
  final int cardId;
  final bool used;

  /// Podejrzana przez rywala.
  final bool seen;
}

enum PlayStatus {
  /// Rywal może jeszcze odpowiedzieć.
  pending,
  active,
  blocked,
  reflected;

  static PlayStatus fromName(String? name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return active;
  }
}

/// Karta zagrana w grze.
class CardPlay {
  const CardPlay({
    required this.id,
    required this.gameId,
    required this.player,
    required this.card,
    this.choice,
    this.status = PlayStatus.pending,
    this.targetId,
  });

  factory CardPlay.fromJson(Map<String, dynamic> json) => CardPlay(
    id: json['id'] as String,
    gameId: json['tournament_game_id'] as String,
    player: (json['player'] as num).toInt(),
    card: SpecialCard.fromJson(json['card'] as Map<String, dynamic>),
    choice: json['choice'] as String?,
    status: PlayStatus.fromName(json['status'] as String?),
    targetId: json['target_id'] as String?,
  );

  final String id;
  final String gameId;
  final int player;
  final SpecialCard card;

  /// Wybór przy zagraniu, np. drużyna dla rywala.
  final String? choice;
  final PlayStatus status;

  /// Na którą kartę odpowiada (tylko Tarcza i Lustro).
  final String? targetId;

  bool get isReaction => card.isReaction;

  bool get isPending => !isReaction && status == PlayStatus.pending;

  bool get works =>
      !isReaction &&
      (status == PlayStatus.active || status == PlayStatus.reflected);

  /// Dla kogo karta działa: po Lustrze przejmuje ją rywal.
  int get beneficiary => status == PlayStatus.reflected ? 3 - player : player;
}

class CardRules {
  const CardRules._();

  /// Czas rywala na odpowiedź.
  static const reactionWindow = Duration(seconds: 15);

  static const defaultPerPlayer = 4;
  static const maxPerPlayer = 6;

  /// Dlaczego nie można teraz zagrać [card] (null = można).
  static String? problem({
    required SpecialCard card,
    required int player,
    required DrawType? drawType,
    required DrawResult draw,
    required List<CardPlay> plays,
    String? choice,
  }) {
    if (card.isReaction) {
      return pendingFor(player, plays) == null
          ? 'Tę kartę zagrywa się tylko w odpowiedzi na kartę rywala.'
          : null;
    }
    if (plays.any((p) => !p.isReaction && p.player == player)) {
      return 'W tej grze zagrałeś już kartę.';
    }
    if (plays.any((p) => p.isPending)) {
      return 'Poczekaj, aż rozstrzygnie się karta rywala.';
    }
    final perPlayer = drawType?.perPlayer ?? false;
    final hasSides = perPlayer || drawType == DrawType.vsAssign;
    switch (card.effect) {
      case CardEffect.redraw:
        if (!hasSides) return 'W tej grze nie ma losowania drużyn ani stron.';
        if (draw.valueFor(player) == null) return 'Najpierw wylosuj.';
      case CardEffect.swap:
        if (!hasSides) return 'W tej grze nie ma losowania drużyn ani stron.';
        if (draw.p1 == null || draw.p2 == null) {
          return 'Najpierw wylosujcie obaj.';
        }
      case CardEffect.pick:
        if (!perPlayer) return 'W tej grze nie losuje się drużyn.';
        if (choice == null) return 'Wybierz, kim ma zagrać rywal.';
      case _:
        break;
    }
    return null;
  }

  /// Zagranie rywala, na które [player] może teraz odpowiedzieć.
  static CardPlay? pendingFor(int player, List<CardPlay> plays) {
    for (final p in plays) {
      if (p.isPending && p.player != player) return p;
    }
    return null;
  }

  /// Losowanie po działaniu karty. Null = karta nie zmienia losowania.
  static DrawResult? changeDraw({
    required CardPlay play,
    required DrawType? drawType,
    required DrawResult draw,
    required List<String> pool,
    required Random random,
  }) {
    final player = play.beneficiary;
    DrawResult values(String? p1, String? p2) => DrawResult(
      p1: p1,
      p2: p2,
      rerollP1: draw.rerollP1,
      rerollP2: draw.rerollP2,
    );
    switch (play.card.effect) {
      case CardEffect.swap:
        return values(draw.p2, draw.p1);
      case CardEffect.pick:
        final choice = play.choice;
        if (choice == null) return null;
        return player == 1 ? values(draw.p1, choice) : values(choice, draw.p2);
      case CardEffect.redraw:
        if (drawType == DrawType.vsAssign) {
          if (pool.length < 2) return null;
          final sides = [...pool]..shuffle(random);
          return values(sides[0], sides[1]);
        }
        final free = [
          for (final team in pool)
            if (team != draw.p1 && team != draw.p2) team,
        ];
        if (free.isEmpty) return null;
        final team = free[random.nextInt(free.length)];
        return player == 1 ? values(team, draw.p2) : values(draw.p1, team);
      case _:
        return null;
    }
  }

  /// Ile razy liczy się dopłata do puli za grę z tymi zagraniami.
  static double potMultiplier(List<CardPlay> plays) {
    var result = 1.0;
    for (final p in plays) {
      if (p.works && p.card.effect == CardEffect.doublePot) result *= 2;
    }
    return result;
  }
}

/// Talia: aktywne karty w tylu sztukach, ile mają ustawione.
class CardDeck {
  const CardDeck._();

  static List<int> build(List<SpecialCard> cards) => [
    for (final c in cards)
      if (c.active)
        for (var i = 0; i < c.copies; i++) c.id,
  ];

  /// Rozdaje po [perPlayer] kart każdemu graczowi.
  static (List<int>, List<int>) deal(
    List<SpecialCard> cards,
    int perPlayer,
    Random random,
  ) {
    final deck = build(cards)..shuffle(random);
    if (deck.length < perPlayer * 2) {
      throw PickException(
        'W talii jest ${deck.length} kart, a potrzeba ${perPlayer * 2}.',
      );
    }
    return (deck.sublist(0, perPlayer), deck.sublist(perPlayer, perPlayer * 2));
  }

  /// Dobiera [count] kart z tego, czego jeszcze nie rozdano ([dealt]).
  static List<int> drawMore({
    required List<SpecialCard> cards,
    required List<int> dealt,
    required int count,
    required Random random,
  }) {
    final deck = build(cards);
    dealt.forEach(deck.remove);
    deck.shuffle(random);
    return deck.take(count).toList();
  }
}
