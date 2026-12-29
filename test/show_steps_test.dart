import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/data/models.dart';
import 'package:jubileusz/data/tournament_repository.dart';
import 'package:jubileusz/domain/awards.dart';
import 'package:jubileusz/domain/cards.dart';
import 'package:jubileusz/services/tournament_csv.dart';
import 'package:jubileusz/state/show_steps.dart';
import 'package:material_ui/material_ui.dart';

const _p1 = Player(id: 'a', name: 'Asinho', colorHex: '#2D8CFF');
const _p2 = Player(id: 'k', name: 'Kokog', colorHex: '#39FF14');

/// Turniej, w którym rozegrano [winners] gier z [total].
TournamentState _state(
  List<int> winners, {
  int total = 5,
  bool finished = false,
  bool drawn = true,
  bool jokerOnNext = false,
  String id = 't1',
}) => TournamentState(
  Tournament(
    id: id,
    name: 'Test',
    player1: _p1,
    player2: _p2,
    color1: Colors.blue,
    color2: Colors.green,
    halftimeDrawn: drawn,
    finished: finished,
    winnerId: finished ? 'a' : null,
  ),
  [
    for (var i = 0; i < total; i++)
      TournamentGame(
        id: 'g$i',
        orderNo: i + 1,
        game: Game(id: i + 1, name: 'Gra ${i + 1}', categoryId: 1),
        done: i < winners.length,
        winner: i < winners.length ? winners[i] : null,
        playedAt: i < winners.length ? DateTime.utc(2027, 1, 30, 10 + i) : null,
        jokerP1: jokerOnNext && i == winners.length,
      ),
  ],
);

void main() {
  test('Pierwsze wczytanie i zmiana turnieju nic nie pokazują', () {
    expect(showStepsAfter(null, _state([1])), isEmpty);
    expect(showStepsAfter(_state([]), _state([1], id: 't2')), isEmpty);
    expect(showStepsAfter(_state([1]), null), isEmpty);
  });

  test('Nowy wynik pokazuje zwycięzcę, bez docinka przed serią', () {
    final steps = showStepsAfter(_state([1]), _state([1, 2]));
    expect(steps, hasLength(1));
    final step = steps.single as ResultStep;
    expect(step.game.id, 'g1');
    expect(step.taunt, isNull);
  });

  test('Trzecia wygrana z rzędu dodaje docinek', () {
    final steps = showStepsAfter(_state([1, 1]), _state([1, 1, 1]));
    expect((steps.first as ResultStep).taunt, isNotNull);
  });

  test('Cofnięcie i kilka gier naraz nie odpalają widowiska', () {
    expect(showStepsAfter(_state([1, 2]), _state([1])), isEmpty);
    expect(showStepsAfter(_state([]), _state([1, 2])), isEmpty);
  });

  test('Półmetek po wyniku, gdy ruletka jeszcze czeka', () {
    final steps = showStepsAfter(
      _state([1, 2], drawn: false),
      _state([1, 2, 1], drawn: false),
    );
    expect(steps.last, isA<HalftimeStep>());
  });

  test('Film AI trafia między gry', () {
    final clips = ['a.mp4', 'b.mp4'];
    var shown = 0;
    final winners = [1, 2, 1, 2, 1];
    for (var n = 1; n <= winners.length; n++) {
      final steps = showStepsAfter(
        _state(winners.sublist(0, n - 1)),
        _state(winners.sublist(0, n)),
        aiClips: clips,
      );
      shown += steps.whereType<VideoStep>().length;
    }
    expect(shown, 2);
  });

  test('Koniec turnieju prowadzi do ekranu mistrza tylko raz', () {
    final all = [1, 1, 2, 2, 1];
    final steps = showStepsAfter(_state(all), _state(all, finished: true));
    expect(steps.single, isA<ChampionStep>());
    expect(
      showStepsAfter(_state(all, finished: true), _state(all, finished: true)),
      isEmpty,
    );
  });

  test('Joker: dźwięk tylko przy zgłoszeniu', () {
    final before = _state([1]);
    final after = _state([1], jokerOnNext: true);
    expect(jokerJustPlayed(before, after), isTrue);
    expect(jokerJustPlayed(after, before), isFalse);
    expect(jokerJustPlayed(after, after), isFalse);
  });

  test('Zagrana karta pokazuje się raz i tylko, gdy czeka', () {
    TournamentState withPlay(PlayStatus? status) {
      final state = _state([1]);
      final next = state.games[1];
      return TournamentState(state.tournament, [
        state.games.first,
        TournamentGame(
          id: next.id,
          game: next.game,
          orderNo: next.orderNo,
          plays: [
            if (status != null)
              CardPlay(
                id: 'k1',
                gameId: next.id,
                player: 1,
                card: const SpecialCard(id: 1, name: 'X', description: ''),
                status: status,
              ),
          ],
        ),
      ]);
    }

    final empty = withPlay(null);
    final pending = withPlay(PlayStatus.pending);
    expect(cardStepsAfter(empty, pending).single.playId, 'k1');
    expect(cardStepsAfter(pending, pending), isEmpty);
    expect(cardStepsAfter(empty, withPlay(PlayStatus.active)), isEmpty);
    expect(cardStepsAfter(null, pending), isEmpty);
  });

  test('Nowa odznaka pokazuje się przy wyniku, który ją dał', () {
    final first = showStepsAfter(_state([]), _state([1])).first as ResultStep;
    expect(first.awards.single.award, Award.firstBlood);
    final third =
        showStepsAfter(_state([1, 1]), _state([1, 1, 1])).first as ResultStep;
    expect(third.awards.single.award, Award.hatTrick);
  });

  test('Eksport ma wiersz na każdą grę', () {
    final csv = tournamentCsv(_state([1, 2]));
    final lines = csv.split('\r\n');
    // Nagłówek, 5 gier, pusty wiersz, suma, pula i koniec pliku.
    expect(lines, hasLength(10));
    expect(lines.first, contains('Punkty Asinho'));
    expect(lines[1], contains('Gra 1'));
  });
}
