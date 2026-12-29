import 'favorite.dart';

/// Odznaki zdobywane w trakcie turnieju.
enum Award {
  firstBlood('Pierwsza krew', 'Wygrana pierwsza gra turnieju'),
  hatTrick('Hat-trick', '3 wygrane z rzędu'),
  onFire('Nie do zatrzymania', '5 wygranych z rzędu'),
  giantSlayer('Pogromca faworyta', '3 wygrane, gdy faworytem był rywal'),
  goliath('Dawid i Goliat', 'Wygrana z mocnym faworytem'),
  sniper('Snajper', '2 trafione Jokery'),
  misfire('Kula w płot', '2 przegrane z Jokerem'),
  shutout('Do zera', 'Wygrana do zera, co najmniej 3:0'),
  jackpot('Jackpot', '6 lub więcej punktów za jedną grę'),
  collector('Człowiek orkiestra', 'Wygrana w każdej kategorii'),
  comeback('Powrót z zaświatów', 'Prowadzenie po stracie co najmniej 5 pkt'),
  halftimeKing('Król półmetka', 'Prowadzenie w połowie turnieju'),
  cardShark('Karciarz', '3 zagrane karty'),
  reflexes('Refleks', 'Karta rywala zatrzymana Tarczą albo Lustrem'),
  lastWord('Ostatnie słowo', 'Wygrana ostatnia gra turnieju');

  const Award(this.label, this.description);

  final String label;
  final String description;
}

/// Odznaka zdobyta przez gracza (1 albo 2).
typedef EarnedAward = ({int player, Award award});

/// Rozegrana gra widziana przez odznaki.
class AwardGame {
  const AwardGame({
    required this.winner,
    required this.points,
    required this.category,
    this.favorite = Favorite.even,
    this.jokerP1 = false,
    this.jokerP2 = false,
    this.shutout = false,
    this.cardsBy = const [],
    this.stoppedBy = const [],
  });

  final int winner;

  /// Punkty zwycięzcy.
  final int points;
  final String category;
  final Favorite favorite;
  final bool jokerP1;
  final bool jokerP2;
  final bool shutout;

  /// Kto zagrał w tej grze kartę.
  final List<int> cardsBy;

  /// Kto zatrzymał kartę rywala.
  final List<int> stoppedBy;

  bool jokerOf(int player) => player == 1 ? jokerP1 : jokerP2;
}

class AwardRules {
  const AwardRules._();

  static const comebackFrom = 5;

  /// [played] w kolejności grania. [categories] to kategorie wszystkich gier
  /// turnieju, [halftimeAfter] – po ilu grach jest półmetek.
  static List<EarnedAward> earned({
    required List<AwardGame> played,
    required Set<String> categories,
    required int halftimeAfter,
    required bool finished,
  }) => [
    for (final player in [1, 2])
      for (final award in Award.values)
        if (_has(award, player, played, categories, halftimeAfter, finished))
          (player: player, award: award),
  ];

  static bool _has(
    Award award,
    int player,
    List<AwardGame> played,
    Set<String> categories,
    int halftimeAfter,
    bool finished,
  ) {
    if (played.isEmpty) return false;
    final won = [
      for (final g in played)
        if (g.winner == player) g,
    ];
    return switch (award) {
      Award.firstBlood => played.first.winner == player,
      Award.hatTrick => _longestRun(player, played) >= 3,
      Award.onFire => _longestRun(player, played) >= 5,
      Award.giantSlayer =>
        won.where((g) => g.favorite.isUnderdog(player)).length >= 3,
      Award.goliath => won.any(
        (g) => g.favorite.isUnderdog(player) && g.favorite.value.abs() == 2,
      ),
      Award.sniper => won.where((g) => g.jokerOf(player)).length >= 2,
      Award.misfire =>
        played.where((g) => g.winner != player && g.jokerOf(player)).length >=
            2,
      Award.shutout => won.any((g) => g.shutout),
      Award.jackpot => won.any((g) => g.points >= 6),
      Award.collector =>
        categories.length >= 3 &&
            {for (final g in won) g.category}.containsAll(categories),
      Award.comeback => _cameBack(player, played),
      Award.halftimeKing =>
        halftimeAfter > 0 &&
            played.length >= halftimeAfter &&
            _lead(player, played.take(halftimeAfter)) > 0,
      Award.cardShark =>
        played.expand((g) => g.cardsBy).where((p) => p == player).length >= 3,
      Award.reflexes => played.any((g) => g.stoppedBy.contains(player)),
      Award.lastWord => finished && played.last.winner == player,
    };
  }

  static int _longestRun(int player, List<AwardGame> played) {
    var best = 0;
    var run = 0;
    for (final g in played) {
      run = g.winner == player ? run + 1 : 0;
      if (run > best) best = run;
    }
    return best;
  }

  /// Przewaga gracza (ujemna, gdy przegrywa).
  static int _lead(int player, Iterable<AwardGame> games) {
    var lead = 0;
    for (final g in games) {
      lead += g.winner == player ? g.points : -g.points;
    }
    return lead;
  }

  static bool _cameBack(int player, List<AwardGame> played) {
    var lead = 0;
    var wasFarBehind = false;
    for (final g in played) {
      lead += g.winner == player ? g.points : -g.points;
      if (lead <= -comebackFrom) wasFarBehind = true;
      if (wasFarBehind && lead > 0) return true;
    }
    return false;
  }
}
