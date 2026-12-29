import 'package:material_ui/material_ui.dart';

import '../core/player_palette.dart';
import '../domain/cards.dart';
import '../domain/draws.dart';
import '../domain/favorite.dart';
import '../domain/media_names.dart';
import '../domain/result_rules.dart';
import '../domain/standings.dart';

typedef Json = Map<String, dynamic>;

double _double(Object? value, [double fallback = 0]) =>
    value is num ? value.toDouble() : fallback;

int? _int(Object? value) => value is num ? value.toInt() : null;

List<String> _strings(Object? value) => [
  if (value is List)
    for (final v in value) v.toString(),
];

Map<String, String> _stringMap(Object? value) => {
  if (value is Map)
    for (final e in value.entries)
      if (e.value is String) e.key.toString(): e.value as String,
};

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

class GameCategory {
  const GameCategory({
    required this.id,
    required this.name,
    this.icon,
    this.sortOrder = 0,
  });

  factory GameCategory.fromJson(Json json) => GameCategory(
    id: _int(json['id']) ?? 0,
    name: json['name'] as String? ?? '',
    icon: json['icon'] as String?,
    sortOrder: _int(json['sort_order']) ?? 0,
  );

  final int id;
  final String name;
  final String? icon;
  final int sortOrder;
}

class Player {
  const Player({required this.id, required this.name, required this.colorHex});

  factory Player.fromJson(Json json) => Player(
    id: json['id'] as String,
    name: json['name'] as String? ?? '?',
    colorHex: json['color'] as String? ?? '#2D8CFF',
  );

  final String id;
  final String name;
  final String colorHex;
}

class Game {
  const Game({
    required this.id,
    required this.name,
    required this.categoryId,
    this.rules = '',
    this.isGroup = false,
    this.components = const [],
    this.weight = 2,
    this.scoreType = ScoreType.single,
    this.scoreTarget,
    this.favorite = Favorite.even,
    this.drawType,
    this.drawLabel,
    this.drawPool = const [],
    this.active = true,
    this.category,
    this.savedMedia = const {},
  });

  factory Game.fromJson(Json json) => Game(
    id: _int(json['id']) ?? 0,
    name: json['name'] as String? ?? '',
    categoryId: _int(json['category_id']) ?? 0,
    rules: json['rules'] as String? ?? '',
    isGroup: json['kind'] == 'group',
    components: _strings(json['components']),
    weight: _int(json['weight']) ?? 2,
    scoreType: ScoreType.fromName(json['score_type'] as String?),
    scoreTarget: _int(json['score_target']),
    favorite: Favorite.fromValue(_int(json['favorite'])),
    drawType: DrawType.fromId(json['draw_type'] as String?),
    drawLabel: json['draw_label'] as String?,
    drawPool: _strings(json['draw_pool']),
    active: json['active'] as bool? ?? true,
    category: json['category'] is Json
        ? GameCategory.fromJson(json['category'] as Json)
        : null,
    savedMedia: _stringMap(json['media']),
  );

  final int id;
  final String name;
  final int categoryId;
  final String rules;
  final bool isGroup;
  final List<String> components;
  final int weight;
  final ScoreType scoreType;
  final int? scoreTarget;
  final Favorite favorite;
  final DrawType? drawType;
  final String? drawLabel;
  final List<String> drawPool;
  final bool active;
  final GameCategory? category;

  /// Nazwy plików zapisane w bazie (kolumna `media`).
  final Map<String, String> savedMedia;

  GameMedia get media => GameMedia.forGame(id, savedMedia);

  /// Krótka nazwa na kafelek: „OLIMPIADA: …” → „OLIMPIADA”.
  String get shortName {
    final colon = name.indexOf(':');
    return isGroup && colon > 0 ? name.substring(0, colon) : name;
  }

  /// Wiersz do zapisu w tabeli `games` (bez id).
  Json toRow() => {
    'name': name,
    'category_id': categoryId,
    'rules': rules,
    'kind': isGroup ? 'group' : 'single',
    'components': isGroup && components.isNotEmpty ? components : null,
    'weight': weight,
    'score_type': scoreType.name,
    'score_target': scoreTarget,
    'favorite': favorite.value,
    'default_odds_p1': favorite.oddsP1,
    'default_odds_p2': favorite.oddsP2,
    'draw_type': drawType?.id,
    'draw_label': drawType == null ? null : drawLabel,
    'draw_pool': drawType == null ? null : drawPool,
    'active': active,
  };
}

class Tournament {
  const Tournament({
    required this.id,
    required this.name,
    required this.player1,
    required this.player2,
    required this.color1,
    required this.color2,
    this.entryFee = 5,
    this.rate = 0.2,
    this.finalBoost = 1,
    this.baseJokers = 3,
    this.bonusJokersP1 = 0,
    this.bonusJokersP2 = 0,
    this.halftimeDrawn = false,
    this.halftimeResult,
    this.finished = false,
    this.winnerId,
    this.cardsMode = CardsMode.off,
    this.isTest = false,
    this.startedAt,
  });

  factory Tournament.fromJson(Json json) => Tournament(
    id: json['id'] as String,
    name: json['name'] as String? ?? 'Turniej',
    player1: Player.fromJson(json['player1'] as Json),
    player2: Player.fromJson(json['player2'] as Json),
    color1: colorFromHex(json['player1_color'] as String?),
    color2: colorFromHex(json['player2_color'] as String?),
    entryFee: _double(json['entry_fee'], 5),
    rate: _double(json['per_game_rate'], 0.2),
    finalBoost: _double(json['final_boost'], 1),
    baseJokers: _int(json['base_jokers']) ?? 3,
    bonusJokersP1: _int(json['bonus_jokers_p1']) ?? 0,
    bonusJokersP2: _int(json['bonus_jokers_p2']) ?? 0,
    halftimeDrawn: json['halftime_bonus_drawn'] as bool? ?? false,
    halftimeResult: json['halftime_bonus_result'] as String?,
    finished: json['status'] == 'finished',
    winnerId: json['winner_id'] as String?,
    cardsMode: CardsMode.fromName(json['cards_mode'] as String?),
    isTest: json['is_test'] as bool? ?? false,
    startedAt: _date(json['started_at']),
  );

  final String id;
  final String name;
  final Player player1;
  final Player player2;
  final Color color1;
  final Color color2;
  final double entryFee;
  final double rate;
  final double finalBoost;
  final int baseJokers;
  final int bonusJokersP1;
  final int bonusJokersP2;
  final bool halftimeDrawn;
  final String? halftimeResult;
  final bool finished;
  final String? winnerId;
  final CardsMode cardsMode;

  /// Próbny turniej: można symulować wyniki, nie trafia do historii.
  final bool isTest;
  final DateTime? startedAt;

  String nameOf(int player) => player == 1 ? player1.name : player2.name;

  Color colorOf(int player) => player == 1 ? color1 : color2;

  /// Strona mistrza: 1, 2 albo 0, gdy turniej trwa.
  int get winnerSide {
    if (winnerId == null) return 0;
    return winnerId == player1.id ? 1 : 2;
  }
}

class TournamentGame {
  const TournamentGame({
    required this.id,
    required this.game,
    required this.orderNo,
    this.favorite = Favorite.even,
    this.done = false,
    this.score1,
    this.score2,
    this.subScores = const [],
    this.winner,
    this.jokerP1 = false,
    this.jokerP2 = false,
    this.pointsP1 = 0,
    this.pointsP2 = 0,
    this.bonuses = const [],
    this.potContribution = 0,
    this.draw = const DrawResult(),
    this.playedAt,
    this.plays = const [],
  });

  factory TournamentGame.fromJson(
    Json json, {
    List<CardPlay> plays = const [],
  }) => TournamentGame(
    plays: plays,
    id: json['id'] as String,
    game: Game.fromJson(json['game'] as Json),
    orderNo: _int(json['order_no']) ?? 0,
    favorite: Favorite.fromValue(_int(json['favorite'])),
    done: json['status'] == 'done',
    score1: _int(json['score_p1']),
    score2: _int(json['score_p2']),
    subScores: [
      if (json['sub_scores'] is List)
        for (final s in json['sub_scores'] as List<dynamic>)
          if (s is Json) SubScore.fromJson(s),
    ],
    winner: _int(json['winner']),
    jokerP1: json['joker_p1'] as bool? ?? false,
    jokerP2: json['joker_p2'] as bool? ?? false,
    pointsP1: _int(json['points_p1']) ?? 0,
    pointsP2: _int(json['points_p2']) ?? 0,
    bonuses: _strings(json['bonuses']),
    potContribution: _double(json['pot_contribution']),
    draw: DrawResult.fromJson(
      json['draw_result'] is Json ? json['draw_result'] as Json : const {},
    ),
    playedAt: _date(json['played_at']),
  );

  final String id;
  final Game game;
  final int orderNo;
  final Favorite favorite;
  final bool done;
  final int? score1;
  final int? score2;
  final List<SubScore> subScores;
  final int? winner;
  final bool jokerP1;
  final bool jokerP2;
  final int pointsP1;
  final int pointsP2;
  final List<String> bonuses;
  final double potContribution;
  final DrawResult draw;
  final DateTime? playedAt;

  /// Karty specjalne zagrane w tej grze.
  final List<CardPlay> plays;

  bool jokerOf(int player) => player == 1 ? jokerP1 : jokerP2;

  String get scoreLabel =>
      score1 == null || score2 == null ? '' : '$score1:$score2';

  /// Wygrana do zera (co najmniej 3:0) w grze na wygrane albo bramki.
  bool get isShutout {
    final a = score1;
    final b = score2;
    final type = game.scoreType;
    if (a == null || b == null) return false;
    if (type != ScoreType.wins && type != ScoreType.match) return false;
    return (a == 0 && b >= 3) || (b == 0 && a >= 3);
  }

  /// Gra liczona w tabeli wyników (null, gdy jeszcze nie rozegrana).
  PlayedGame? get played {
    final side = winner;
    if (!done || side == null) return null;
    return PlayedGame(
      winner: side,
      pointsP1: pointsP1,
      pointsP2: pointsP2,
      category: game.category?.name ?? 'Inne',
    );
  }
}
