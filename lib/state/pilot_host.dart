import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/router.dart';
import '../data/errors.dart';
import '../data/models.dart';
import '../data/supabase_providers.dart';
import '../domain/cards.dart';
import '../domain/media_names.dart';
import '../domain/pilot_protocol.dart';
import '../services/media_files.dart';
import 'auth_providers.dart';
import 'card_table.dart';
import 'media_provider.dart';
import 'settings_provider.dart';
import 'sound_player.dart';
import 'tournament_controller.dart';

/// Sesja pilotów na ekranie głównym.
class PilotSession {
  const PilotSession({required this.code, this.phones = const {}});

  final String code;

  /// Gracz → numer telefonu, który zajął jego miejsce.
  final Map<int, String> phones;

  bool taken(int player) => phones.containsKey(player);
}

/// Czy ten ekran ma przyjmować telefony. Windows robi to zawsze,
/// inne urządzenia dopiero po otwarciu okna „Telefony”.
class PilotWanted extends Notifier<bool> {
  @override
  bool build() => mediaSupported;

  void enable() => state = true;
}

final pilotWantedProvider = NotifierProvider<PilotWanted, bool>(
  PilotWanted.new,
);

/// Odbiera zlecenia z telefonów, wykonuje je i odsyła każdemu tylko jego
/// karty. Null = ten ekran nie przyjmuje telefonów.
class PilotHost extends Notifier<PilotSession?> {
  static const _codeKey = 'pilot_code';
  static const _soundGap = Duration(seconds: 2);

  RealtimeChannel? _channel;
  final Map<int, DateTime> _lastSound = {};

  /// Zlecenia wykonujemy po kolei, żeby dwa telefony się nie wyprzedzały.
  Future<void> _queue = Future.value();

  @override
  PilotSession? build() {
    if (!ref.watch(isHostProvider) || !ref.watch(pilotWantedProvider)) {
      return null;
    }
    final store = ref.watch(settingsStoreProvider);
    final client = ref.watch(supabaseProvider);
    final router = ref.watch(routerProvider);

    var code = PilotCode.clean(store.text(_codeKey));
    if (code == null) {
      code = PilotCode.create(Random.secure());
      unawaited(store.setText(_codeKey, code));
    }
    final channel = client
        .channel('pilot-$code')
        .onBroadcast(event: 'pilot', callback: _onMessage)
        .subscribe();
    _channel = channel;

    ref.listen(tournamentProvider, (_, _) => _refreshPhones());
    // Zmiana ekranu = inna gra, której dotyczą Joker i karty.
    router.routerDelegate.addListener(_refreshPhones);
    ref.onDispose(() {
      router.routerDelegate.removeListener(_refreshPhones);
      _channel = null;
      unawaited(client.removeChannel(channel));
    });

    return PilotSession(
      code: code,
      phones: {
        for (final player in [1, 2]) player: ?store.text(_phoneKey(player)),
      },
    );
  }

  static String _phoneKey(int player) => 'pilot_phone_$player';

  /// Zwalnia miejsca i zmienia kod – stare telefony tracą połączenie.
  void reset() {
    final store = ref.read(settingsStoreProvider);
    unawaited(store.setText(_codeKey, null));
    unawaited(store.setText(_phoneKey(1), null));
    unawaited(store.setText(_phoneKey(2), null));
    ref.invalidateSelf();
  }

  void _onMessage(Map<String, dynamic> raw) {
    final command = PilotCommand.parse(raw);
    if (command == null) return;
    _enqueue(() => _handle(command));
  }

  /// Błąd jednego zlecenia nie może zatrzymać następnych.
  void _enqueue(Future<void> Function() action) {
    _queue = _queue.then((_) => action()).catchError((Object _) {});
  }

  Future<void> _handle(PilotCommand command) async {
    if (!ref.mounted) return;
    try {
      _claim(command);
      final message = await _run(command);
      if (ref.mounted) await _reply(command, message: message);
    } catch (error) {
      if (ref.mounted) {
        await _reply(command, message: friendlyError(error), accepted: false);
      }
    }
  }

  /// Miejsce gracza należy do pierwszego telefonu. Dzięki temu rywal nie
  /// podejrzy kart, wybierając cudze imię.
  void _claim(PilotCommand command) {
    final session = state;
    if (session == null) throw const AppException('Ekran jest wylogowany.');
    final owner = session.phones[command.player];
    if (owner == command.from) return;
    if (owner != null) {
      throw const AppException(
        'To miejsce zajął już inny telefon. '
        'Zwolnisz je na głównym ekranie: Telefony → Odłącz.',
      );
    }
    if (session.phones.containsValue(command.from)) {
      throw const AppException(
        'Ten telefon jest już drugim graczem. '
        'Zmienisz to na głównym ekranie: Telefony → Odłącz.',
      );
    }
    state = PilotSession(
      code: session.code,
      phones: {...session.phones, command.player: command.from},
    );
    unawaited(
      ref
          .read(settingsStoreProvider)
          .setText(_phoneKey(command.player), command.from),
    );
  }

  Future<String?> _run(PilotCommand command) async {
    final value = command.value;
    switch (command.action) {
      case PilotAction.hello:
        return null;
      case PilotAction.stop:
        ref.read(soundPlayerProvider).stopEffect();
        return null;
      case PilotAction.sound:
        if (value is! String || !_sounds.contains(value)) {
          throw const AppException('Nie ma tego dźwięku.');
        }
        final now = DateTime.now();
        final last = _lastSound[command.player];
        if (last != null && now.difference(last) < _soundGap) {
          throw const AppException('Spokojnie, za szybko!');
        }
        _lastSound[command.player] = now;
        unawaited(ref.read(soundPlayerProvider).effect([value]));
        return null;
      case PilotAction.joker:
        final game = _currentGame;
        final tournament = ref.read(tournamentProvider).value;
        if (game == null || tournament == null) {
          throw const AppException('Nie ma teraz żadnej gry.');
        }
        final on = value == true;
        if (on == game.jokerOf(command.player)) return null;
        if (on && tournament.jokersLeft(command.player) == 0) {
          throw const AppException('Nie masz już Jokerów.');
        }
        await ref
            .read(tournamentProvider.notifier)
            .run((r) => r.setJoker(game, command.player, on));
        return on ? 'Joker zgłoszony!' : 'Joker wycofany.';
      case PilotAction.card:
        final game = _currentGame;
        if (game == null) {
          throw const AppException('Nie ma teraz żadnej gry.');
        }
        final cards = await ref.read(cardsProvider.future);
        SpecialCard? card;
        for (final c in cards) {
          if (c.id == value) card = c;
        }
        if (card == null) throw const AppException('Nie ma takiej karty.');
        await ref
            .read(cardTableProvider)
            .play(
              gameId: game.id,
              player: command.player,
              card: card,
              choice: command.choice,
            );
        return 'Zagrano: ${card.name}';
    }
  }

  /// Gra otwarta na głównym ekranie, a poza nią – następna w kolejce.
  TournamentGame? get _currentGame {
    final state = ref.read(tournamentProvider).value;
    if (state == null) return null;
    final path = ref
        .read(routerProvider)
        .routerDelegate
        .currentConfiguration
        .uri
        .pathSegments;
    if (path.length == 2 && path.first == 'gra') {
      final open = state.gameById(path.last);
      if (open != null && !open.done) return open;
    }
    return state.next;
  }

  List<String> get _sounds {
    final library = ref.read(mediaLibraryProvider).value;
    if (library == null) return const [];
    return [
      for (final (_, file) in soundboardSounds)
        if (library.path(file) != null) file,
    ];
  }

  void _refreshPhones() {
    // Zmiana ekranu przychodzi w trakcie budowania, więc odkładamy wysyłkę.
    _enqueue(() async {
      final session = ref.mounted ? state : null;
      if (session == null) return;
      for (final MapEntry(key: player, value: phone)
          in session.phones.entries) {
        await _send(phone, player);
      }
    });
  }

  Future<void> _reply(
    PilotCommand command, {
    String? message,
    bool accepted = true,
  }) async {
    // Obcy telefon dostaje tylko odmowę, bez kart.
    final owner = state?.phones[command.player] == command.from;
    if (owner) {
      await _send(
        command.from,
        command.player,
        number: command.number,
        message: message,
        accepted: accepted,
      );
    } else {
      await _push(
        PilotReply(
          to: command.from,
          number: command.number,
          message: message,
          accepted: false,
          owner: false,
        ),
      );
    }
  }

  Future<void> _send(
    String phone,
    int player, {
    int number = 0,
    String? message,
    bool accepted = true,
  }) async {
    final tournament = ref.read(tournamentProvider).value?.tournament;
    var hands = const <HandCard>[];
    if (tournament != null && tournament.cardsMode == CardsMode.app) {
      try {
        hands = await ref
            .read(cardRepositoryProvider)
            .fetchHands(tournament.id);
      } catch (_) {
        // Bez sieci telefon zostaje przy ostatnim widoku.
        return;
      }
    }
    if (!ref.mounted) return;
    await _push(
      PilotReply(
        to: phone,
        number: number,
        message: message,
        accepted: accepted,
        gameId: _currentGame?.id,
        sounds: _sounds,
        hand: [
          for (final h in hands)
            if (h.player == player && !h.used) h.cardId,
        ],
        seen: [
          for (final h in hands)
            if (h.player != player && !h.used && h.seen) h.cardId,
        ],
      ),
    );
  }

  Future<void> _push(PilotReply reply) async {
    try {
      await _channel?.sendBroadcastMessage(
        event: 'screen',
        payload: reply.encode(),
      );
    } catch (_) {
      // Telefon sam zapyta ponownie za kilkanaście sekund.
    }
  }
}

final pilotHostProvider = NotifierProvider<PilotHost, PilotSession?>(
  PilotHost.new,
);
