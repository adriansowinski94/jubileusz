import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/domain/pilot_protocol.dart';

/// Tak wiadomość przechodzi przez sieć.
Map<String, dynamic> _wire(Map<String, dynamic> data) =>
    jsonDecode(jsonEncode({...data, 'type': 'broadcast', 'event': 'pilot'}))
        as Map<String, dynamic>;

void main() {
  test('Zlecenie z telefonu przechodzi w obie strony', () {
    const sent = PilotCommand(
      from: 'telefon',
      player: 2,
      action: PilotAction.card,
      number: 7,
      value: 12,
      choice: 'Arsenal',
    );
    final got = PilotCommand.parse(_wire(sent.encode()));
    expect(got?.from, 'telefon');
    expect(got?.player, 2);
    expect(got?.action, PilotAction.card);
    expect(got?.number, 7);
    expect(got?.value, 12);
    expect(got?.choice, 'Arsenal');
  });

  test('Śmieci i nieznane zlecenia są odrzucane', () {
    expect(PilotCommand.parse({}), isNull);
    expect(PilotCommand.parse({'data': 'x'}), isNull);
    expect(
      PilotCommand.parse({
        'data': {'from': 'a', 'player': 3, 'do': 'sound'},
      }),
      isNull,
    );
    expect(
      PilotCommand.parse({
        'data': {'from': 'a', 'player': 1, 'do': 'usun_wszystko'},
      }),
      isNull,
    );
  });

  test('Odpowiedź ekranu, także zagnieżdżona przez REST', () {
    const sent = PilotReply(
      to: 'telefon',
      message: 'OK',
      gameId: 'g1',
      sounds: ['kop.mp3'],
      hand: [3, 5],
      seen: [8],
    );
    for (final raw in [
      _wire(sent.encode()),
      {'payload': _wire(sent.encode())},
    ]) {
      final got = PilotReply.parse(raw);
      expect(got?.to, 'telefon');
      expect(got?.accepted, isTrue);
      expect(got?.owner, isTrue);
      expect(got?.gameId, 'g1');
      expect(got?.sounds, ['kop.mp3']);
      expect(got?.hand, [3, 5]);
      expect(got?.seen, [8]);
    }
  });

  test('Kod sesji: tworzenie, czyszczenie i link', () {
    for (var seed = 0; seed < 50; seed++) {
      final code = PilotCode.create(Random(seed));
      expect(PilotCode.clean(code), code);
    }
    expect(PilotCode.clean(' abc-234 '), 'ABC234');
    expect(PilotCode.clean('ABC'), isNull);
    expect(PilotCode.clean('ABC10O'), isNull);
    expect(PilotCode.clean(null), isNull);
    expect(
      PilotCode.link('https://x.dev/', 'ABC234'),
      'https://x.dev/#/pilot?kod=ABC234',
    );
  });
}
