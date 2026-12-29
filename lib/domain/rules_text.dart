import 'cards.dart';
import 'favorite.dart';
import 'scoring.dart';

class RulesSection {
  const RulesSection(this.title, this.lines);

  final String title;
  final List<String> lines;
}

String _odds(double value) => value.toStringAsFixed(2).replaceAll('.', ',');

/// Zasady pokazywane w apce. Liczby pochodzą ze [ScoringRules] i [Favorite],
/// więc tekst nie rozjedzie się z tym, co apka naprawdę liczy.
List<RulesSection> buildRules() => [
  const RulesSection('Punkty za grę', [
    'Punkty dostaje zwycięzca gry.',
    '1 pkt – krótka gra party.',
    '2 pkt – normalny mecz albo bijatyka.',
    '3 pkt – grupa kilku gier, np. Olimpiada.',
    'Remisów nie ma – gracie dogrywkę.',
  ]),
  const RulesSection('Pokonanie faworyta', [
    '+${ScoringRules.underdogBonus} pkt, jeśli wygrasz grę, '
        'w której faworytem był rywal.',
  ]),
  const RulesSection('Jokery', [
    'Każdy ma ${ScoringRules.baseJokers} Jokery na cały turniej.',
    'Jokera zgłaszasz przed grą.',
    'Wygrywasz z Jokerem: wszystkie punkty za grę '
        '×${ScoringRules.jokerMultiplier}.',
    'Przegrywasz z Jokerem: rywal dostaje dodatkowo '
        '+${ScoringRules.lostJokerPoints} pkt.',
    'Na półmetku ruletka losuje dodatkowego Jokera: '
        'dla jednego z Was albo dla obu.',
  ]),
  RulesSection('Karty specjalne', [
    'Zagrywasz je z telefonu przed grą, najwyżej jedną na grę.',
    'Rywal nie widzi, co masz na ręku. Po zagraniu ma '
        '${CardRules.reactionWindow.inSeconds} sekund na Tarczę albo Lustro.',
    'Tarcza i Lustro nie liczą się do limitu jednej karty.',
    'Zagrana karta przepada. Karty nie zmieniają punktów.',
  ]),
  RulesSection('Pula pieniędzy', [
    'Wpisowe obu graczy, a po każdej grze pula rośnie o stawkę × kurs '
        'zwycięzcy.',
    'Kursy: równo ${_odds(Favorite.even.oddsP1)}, '
        'lekki faworyt ${_odds(Favorite.p1Light.oddsP1)} '
        '(rywal ${_odds(Favorite.p1Light.oddsP2)}), '
        'mocny faworyt ${_odds(Favorite.p1Strong.oddsP1)} '
        '(rywal ${_odds(Favorite.p1Strong.oddsP2)}).',
    'Przed ostatnią grą możecie podbić pulę mnożnikiem do ×2.',
    'Zwycięzca turnieju bierze całość. Kursy nie wpływają na punkty.',
  ]),
  const RulesSection('Koniec turnieju', [
    'Wygrywa gracz z większą liczbą punktów.',
    'Przy równej liczbie punktów losujemy dodatkową grę.',
  ]),
];

/// Przykłady liczone tym samym kodem co prawdziwe wyniki.
List<(String, int)> buildRulesExamples() {
  int win({bool underdog = false, bool joker = false, bool rival = false}) =>
      ScoringRules.points(
        winner: 1,
        weight: 2,
        favorite: underdog ? Favorite.p2Light : Favorite.even,
        jokerP1: joker,
        jokerP2: rival,
      ).p1;
  return [
    ('Zwykła wygrana', win()),
    ('Wygrana z faworytem', win(underdog: true)),
    ('Wygrana z Jokerem', win(joker: true)),
    ('Wygrana z faworytem i z Jokerem', win(underdog: true, joker: true)),
    ('Wygrana, a rywal zagrał Jokera', win(rival: true)),
  ];
}
