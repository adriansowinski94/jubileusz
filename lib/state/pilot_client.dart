import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_providers.dart';
import '../domain/pilot_protocol.dart';
import 'settings_provider.dart';

enum PilotStatus { off, connecting, connected, lost }

/// Stan pilota na telefonie.
class PilotLink {
  const PilotLink({
    this.code,
    this.player,
    this.status = PilotStatus.off,
    this.view,
    this.message,
    this.messageOk = true,
    this.messageNumber = 0,
  });

  final String? code;
  final int? player;
  final PilotStatus status;

  /// Ostatni widok z ekranu głównego: karty, dźwięki, bieżąca gra.
  final PilotReply? view;

  /// Ostatnia odpowiedź do pokazania ([messageNumber] rośnie z każdą).
  final String? message;
  final bool messageOk;
  final int messageNumber;
}

/// Łączy telefon z ekranem głównym i wysyła zlecenia.
class PilotClient extends Notifier<PilotLink> {
  static const _idKey = 'pilot_id';
  static const _codeKey = 'pilot_last_code';
  static const _playerKey = 'pilot_last_player';
  static const _pingEvery = Duration(seconds: 15);
  static const _patience = Duration(seconds: 6);

  late String _id;
  RealtimeChannel? _channel;
  Timer? _ping;
  Timer? _timeout;
  int _number = 0;

  @override
  PilotLink build() {
    final store = ref.watch(settingsStoreProvider);
    var id = store.text(_idKey);
    if (id == null) {
      id = PilotCode.create(Random.secure(), 20);
      unawaited(store.setText(_idKey, id));
    }
    _id = id;
    ref.onDispose(_close);
    return PilotLink(code: PilotCode.clean(store.text(_codeKey)));
  }

  /// Gracz wybrany poprzednio na tym telefonie dla [code].
  int? lastPlayer(String code) {
    final store = ref.read(settingsStoreProvider);
    if (store.text(_codeKey) != code) return null;
    return int.tryParse(store.text(_playerKey) ?? '');
  }

  void connect(String code, int player) {
    _close();
    state = PilotLink(
      code: code,
      player: player,
      status: PilotStatus.connecting,
      messageNumber: state.messageNumber,
    );
    final channel = ref
        .read(supabaseProvider)
        .channel('pilot-$code')
        .onBroadcast(event: 'screen', callback: _onMessage);
    _channel = channel;
    channel.subscribe((status, _) {
      if (status == RealtimeSubscribeStatus.subscribed) hello();
    });
    _ping = Timer.periodic(_pingEvery, (_) => hello());
    _startTimeout();
  }

  void disconnect() {
    _close();
    unawaited(ref.read(settingsStoreProvider).setText(_playerKey, null));
    state = PilotLink(code: state.code, messageNumber: state.messageNumber);
  }

  /// Sprawdza, czy ekran żyje, i odświeża widok.
  void hello() => send(PilotAction.hello);

  void send(PilotAction action, {Object? value, String? choice}) {
    final player = state.player;
    final channel = _channel;
    if (player == null || channel == null) return;
    _startTimeout();
    final command = PilotCommand(
      from: _id,
      player: player,
      action: action,
      number: ++_number,
      value: value,
      choice: choice,
    );
    unawaited(
      channel
          .sendBroadcastMessage(event: 'pilot', payload: command.encode())
          .then<void>((_) {}, onError: (Object _) {}),
    );
  }

  void _startTimeout() {
    if (_timeout?.isActive ?? false) return;
    _timeout = Timer(_patience, () {
      if (!ref.mounted) return;
      _update(status: PilotStatus.lost);
    });
  }

  void _onMessage(Map<String, dynamic> raw) {
    final reply = PilotReply.parse(raw);
    if (reply == null || reply.to != _id || !ref.mounted) return;
    _timeout?.cancel();
    // Miejsce zajęte albo zwolnione na ekranie: wracamy do wyboru gracza.
    if (!reply.owner) {
      final code = state.code;
      final number = state.messageNumber + 1;
      _close();
      state = PilotLink(
        code: code,
        message: reply.message,
        messageOk: false,
        messageNumber: number,
      );
      return;
    }
    if (state.status != PilotStatus.connected) {
      final store = ref.read(settingsStoreProvider);
      unawaited(store.setText(_codeKey, state.code));
      unawaited(store.setText(_playerKey, '${state.player}'));
    }
    final message = reply.message;
    state = PilotLink(
      code: state.code,
      player: state.player,
      status: PilotStatus.connected,
      view: reply,
      message: message ?? state.message,
      messageOk: message == null ? state.messageOk : reply.accepted,
      messageNumber: message == null
          ? state.messageNumber
          : state.messageNumber + 1,
    );
  }

  void _update({required PilotStatus status}) {
    state = PilotLink(
      code: state.code,
      player: state.player,
      status: status,
      view: state.view,
      message: state.message,
      messageOk: state.messageOk,
      messageNumber: state.messageNumber,
    );
  }

  void _close() {
    _ping?.cancel();
    _timeout?.cancel();
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      unawaited(
        channel.unsubscribe().then<void>((_) {}, onError: (Object _) {}),
      );
    }
  }
}

final pilotClientProvider = NotifierProvider<PilotClient, PilotLink>(
  PilotClient.new,
);
