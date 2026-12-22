import 'dart:math';

/// Rodzaj losowania przed grą (kolumna `draw_type`).
enum DrawType {
  teamsReroll('teams_reroll', 'Drużyny, 1 zmiana na gracza'),
  teamsFixed('teams_fixed', 'Drużyny bez zmiany'),
  vsAssign('vs_assign', 'Przydział stron'),
  general('general', 'Jedna wartość dla obu'),
  order('order', 'Kolejność');

  const DrawType(this.id, this.label);

  final String id;
  final String label;

  bool get perPlayer => this == teamsReroll || this == teamsFixed;

  static DrawType? fromId(String? id) {
    for (final t in values) {
      if (t.id == id) return t;
    }
    return null;
  }
}

/// Zapisany wynik losowania (kolumna `draw_result`).
class DrawResult {
  const DrawResult({
    this.general,
    this.p1,
    this.p2,
    this.order = const [],
    this.rerollP1 = false,
    this.rerollP2 = false,
  });

  factory DrawResult.fromJson(Map<String, dynamic> json) => DrawResult(
    general: json['general'] as String?,
    p1: json['p1'] as String?,
    p2: json['p2'] as String?,
    order: [
      for (final v in (json['order'] as List<dynamic>? ?? const []))
        v.toString(),
    ],
    rerollP1: json['reroll_p1'] as bool? ?? false,
    rerollP2: json['reroll_p2'] as bool? ?? false,
  );

  final String? general;
  final String? p1;
  final String? p2;
  final List<String> order;

  /// Czy gracz wykorzystał już swoją zmianę.
  final bool rerollP1;
  final bool rerollP2;

  String? valueFor(int player) => player == 1 ? p1 : p2;

  bool rerollUsed(int player) => player == 1 ? rerollP1 : rerollP2;

  Map<String, dynamic> toJson() => {
    'general': ?general,
    'p1': ?p1,
    'p2': ?p2,
    if (order.isNotEmpty) 'order': order,
    if (rerollP1) 'reroll_p1': true,
    if (rerollP2) 'reroll_p2': true,
  };
}

class DrawEngine {
  const DrawEngine._();

  /// Czy można teraz losować. Dla drużyn [player] to 1 albo 2.
  static bool canDraw(DrawType type, DrawResult current, {int player = 0}) {
    switch (type) {
      case DrawType.teamsReroll:
        return current.valueFor(player) == null || !current.rerollUsed(player);
      case DrawType.teamsFixed:
        return current.valueFor(player) == null;
      case DrawType.vsAssign:
        return current.p1 == null;
      case DrawType.general:
        return current.general == null;
      case DrawType.order:
        return current.order.isEmpty;
    }
  }

  static DrawResult draw({
    required DrawType type,
    required List<String> pool,
    required DrawResult current,
    required Random random,
    int player = 0,
  }) {
    if (pool.isEmpty) throw StateError('Pula losowania jest pusta.');
    switch (type) {
      case DrawType.general:
        return DrawResult(general: pool[random.nextInt(pool.length)]);
      case DrawType.order:
        return DrawResult(order: [...pool]..shuffle(random));
      case DrawType.vsAssign:
        if (pool.length < 2) throw StateError('Potrzebne są 2 strony.');
        final sides = [...pool]..shuffle(random);
        return DrawResult(p1: sides[0], p2: sides[1]);
      case DrawType.teamsReroll:
      case DrawType.teamsFixed:
        // Bez drużyny rywala i bez własnej poprzedniej.
        final free = [
          for (final team in pool)
            if (team != current.p1 && team != current.p2) team,
        ];
        if (free.isEmpty) throw StateError('Brak wolnych drużyn w puli.');
        final team = free[random.nextInt(free.length)];
        final isReroll = current.valueFor(player) != null;
        return DrawResult(
          p1: player == 1 ? team : current.p1,
          p2: player == 2 ? team : current.p2,
          rerollP1: current.rerollP1 || (player == 1 && isReroll),
          rerollP2: current.rerollP2 || (player == 2 && isReroll),
        );
    }
  }
}

/// Ruletka na półmetku: kto dostaje dodatkowego Jokera.
enum HalftimePrize {
  p1,
  p2,
  both;

  static HalftimePrize draw(Random random) =>
      values[random.nextInt(values.length)];

  int get jokersP1 => this == p2 ? 0 : 1;
  int get jokersP2 => this == p1 ? 0 : 1;
}
