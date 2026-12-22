/// Kto jest faworytem gry. [value] to kolumna `favorite` w bazie:
/// od -2 (mocno gracz 1) przez 0 (równo) do 2 (mocno gracz 2).
/// Kurs wynika z poziomu i wpływa tylko na pulę pieniędzy.
enum Favorite {
  p1Strong(-2, 1.20, 3.00),
  p1Light(-1, 1.50, 2.10),
  even(0, 1.85, 1.85),
  p2Light(1, 2.10, 1.50),
  p2Strong(2, 3.00, 1.20);

  const Favorite(this.value, this.oddsP1, this.oddsP2);

  final int value;
  final double oddsP1;
  final double oddsP2;

  static Favorite fromValue(int? value) {
    for (final f in values) {
      if (f.value == value) return f;
    }
    return even;
  }

  /// Strona faworyta: 1, 2 albo 0 (równo).
  int get side => value == 0 ? 0 : (value < 0 ? 1 : 2);

  double oddsFor(int player) => player == 1 ? oddsP1 : oddsP2;

  /// Czy [player] (1 lub 2) gra jako niefaworyt.
  bool isUnderdog(int player) => side != 0 && side != player;

  String label(String p1, String p2) => switch (this) {
    p1Strong => '$p1 mocno',
    p1Light => '$p1 lekko',
    even => 'Równo',
    p2Light => '$p2 lekko',
    p2Strong => '$p2 mocno',
  };
}
