import 'favorite.dart';

/// Pula pieniędzy: wpisowe obu graczy + dopłata za każdą grę,
/// na końcu razy finałowy boost. Zwycięzca turnieju bierze całość.
class PotRules {
  const PotRules._();

  static const minBoost = 1.0;
  static const maxBoost = 2.0;

  static double round2(double value) => (value * 100).round() / 100;

  static double contribution({
    required double rate,
    required Favorite favorite,
    required int winner,
    double multiplier = 1,
  }) => round2(rate * favorite.oddsFor(winner) * multiplier);

  static double total({
    required double entryFee,
    required Iterable<double> contributions,
    double boost = 1,
  }) {
    final sum = contributions.fold<double>(0, (a, b) => a + b);
    return round2((entryFee * 2 + sum) * boost);
  }

  /// Najniższa i najwyższa możliwa pula (bez finałowego boostu).
  static ({double min, double max}) forecast({
    required double entryFee,
    required double rate,
    required Iterable<Favorite> favorites,
  }) {
    final low = <double>[];
    final high = <double>[];
    for (final f in favorites) {
      final a = contribution(rate: rate, favorite: f, winner: 1);
      final b = contribution(rate: rate, favorite: f, winner: 2);
      low.add(a < b ? a : b);
      high.add(a < b ? b : a);
    }
    return (
      min: total(entryFee: entryFee, contributions: low),
      max: total(entryFee: entryFee, contributions: high),
    );
  }

  static String format(double value) =>
      '${value.toStringAsFixed(2).replaceAll('.', ',')} zł';
}
