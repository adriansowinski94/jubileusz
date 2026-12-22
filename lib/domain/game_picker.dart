import 'dart:math';

/// Gra widziana przez losowanie: tylko numer i kategoria.
class PickItem {
  const PickItem(this.id, this.categoryId);

  final int id;
  final int categoryId;
}

class PickException implements Exception {
  const PickException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Losowanie gier do turnieju z limitami na kategorie.
class GamePicker {
  const GamePicker._();

  /// Zwraca [count] numerów gier. [locked] zostają wybrane na pewno.
  /// [quotas]: kategoria → dokładna liczba gier; kategorie bez wpisu
  /// dopełniają resztę. [names] służy do komunikatów.
  static List<int> pick({
    required List<PickItem> pool,
    required int count,
    required Random random,
    Map<int, int> quotas = const {},
    Set<int> locked = const {},
    Map<int, String> names = const {},
  }) {
    if (pool.length < count) {
      throw PickException('W puli jest tylko ${pool.length} gier.');
    }
    final picked = [
      for (final g in pool)
        if (locked.contains(g.id)) g,
    ];
    if (picked.length > count) {
      throw PickException('Zaznaczono już więcej niż $count gier.');
    }

    final free = [
      for (final g in pool)
        if (!locked.contains(g.id)) g,
    ]..shuffle(random);

    for (final entry in quotas.entries) {
      final name = names[entry.key] ?? 'kategoria ${entry.key}';
      final have = picked.where((g) => g.categoryId == entry.key).length;
      final need = entry.value - have;
      if (need < 0) {
        throw PickException(
          '$name: zaznaczono $have, a limit to ${entry.value}.',
        );
      }
      final fromCategory = free
          .where((g) => g.categoryId == entry.key)
          .take(need)
          .toList();
      if (fromCategory.length < need) {
        throw PickException('$name: w puli jest za mało gier.');
      }
      picked.addAll(fromCategory);
      free.removeWhere((g) => g.categoryId == entry.key);
    }

    final missing = count - picked.length;
    if (missing < 0) {
      throw PickException('Limity kategorii przekraczają $count gier.');
    }
    if (free.length < missing) {
      throw const PickException(
        'Limity są za niskie – brakuje gier w pozostałych kategoriach.',
      );
    }
    picked.addAll(free.take(missing));
    return [for (final g in picked) g.id]..shuffle(random);
  }
}
