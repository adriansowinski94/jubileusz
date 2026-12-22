import 'dart:math';

/// Po których grach pokazać filmy AI. Plan zależy tylko od turnieju,
/// więc po restarcie apki jest taki sam i żaden film się nie powtórzy.
class AiClipPlan {
  const AiClipPlan._();

  /// Mapa: liczba rozegranych gier → numer filmu (od 0).
  static Map<int, int> build({
    required String seed,
    required int games,
    required int clips,
  }) {
    final halftime = (games + 1) ~/ 2;
    // Nie po pierwszej grze, nie na półmetku i nie po ostatniej.
    final slots = [
      for (var n = 2; n < games; n++)
        if (n != halftime) n,
    ];
    final count = min(clips, slots.length);
    if (count <= 0) return const {};

    final random = Random(_hash(seed));
    final order = [for (var i = 0; i < clips; i++) i]..shuffle(random);
    final plan = <int, int>{};
    for (var i = 0; i < count; i++) {
      // Równe odcinki turnieju, w każdym jeden film w losowym miejscu.
      final from = i * slots.length ~/ count;
      final to = (i + 1) * slots.length ~/ count;
      plan[slots[from + random.nextInt(to - from)]] = order[i];
    }
    return plan;
  }

  /// Stały skrót tekstu (`hashCode` może się różnić między uruchomieniami).
  static int _hash(String text) {
    var hash = 7;
    for (final unit in text.codeUnits) {
      hash = (hash * 31 + unit) & 0x3fffffff;
    }
    return hash;
  }
}
