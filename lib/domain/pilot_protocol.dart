import 'dart:math';

/// Co telefon może zlecić ekranowi głównemu.
enum PilotAction { hello, sound, stop, joker, card }

/// Wiadomość telefon → ekran główny.
class PilotCommand {
  const PilotCommand({
    required this.from,
    required this.player,
    required this.action,
    this.number = 0,
    this.value,
    this.choice,
  });

  /// Null, gdy wiadomość jest niepełna albo z innej wersji apki.
  static PilotCommand? parse(Map<String, dynamic> raw) {
    final data = pilotData(raw);
    final from = data['from'];
    final player = data['player'];
    final action = PilotAction.values.asNameMap()[data['do']];
    if (from is! String || from.isEmpty || action == null) return null;
    if (player is! num || (player != 1 && player != 2)) return null;
    final number = data['number'];
    final choice = data['choice'];
    return PilotCommand(
      from: from,
      player: player.toInt(),
      action: action,
      number: number is num ? number.toInt() : 0,
      value: data['value'],
      choice: choice is String ? choice : null,
    );
  }

  /// Stały numer telefonu.
  final String from;
  final int player;
  final PilotAction action;

  /// Numer zlecenia – wraca w odpowiedzi.
  final int number;

  /// Plik dźwięku, numer karty albo włączenie Jokera.
  final Object? value;
  final String? choice;

  Map<String, dynamic> encode() => {
    'data': {
      'from': from,
      'player': player,
      'do': action.name,
      'number': number,
      'value': value,
      'choice': choice,
    },
  };
}

/// Wiadomość ekran główny → jeden telefon.
class PilotReply {
  const PilotReply({
    required this.to,
    this.number = 0,
    this.accepted = true,
    this.owner = true,
    this.message,
    this.gameId,
    this.sounds = const [],
    this.hand = const [],
    this.seen = const [],
  });

  static PilotReply? parse(Map<String, dynamic> raw) {
    final data = pilotData(raw);
    final to = data['to'];
    if (to is! String) return null;
    final number = data['number'];
    return PilotReply(
      to: to,
      number: number is num ? number.toInt() : 0,
      accepted: data['ok'] == true,
      owner: data['owner'] == true,
      message: data['message'] as String?,
      gameId: data['game'] as String?,
      sounds: _strings(data['sounds']),
      hand: _numbers(data['hand']),
      seen: _numbers(data['seen']),
    );
  }

  final String to;
  final int number;
  final bool accepted;

  /// Czy telefon ma miejsce tego gracza. Bez niego nie dostaje kart.
  final bool owner;
  final String? message;

  /// Gra, której dotyczą Joker i karty.
  final String? gameId;

  /// Pliki dźwięków dostępnych na ekranie głównym.
  final List<String> sounds;

  /// Numery kart na ręku tego gracza.
  final List<int> hand;

  /// Podejrzane karty rywala.
  final List<int> seen;

  Map<String, dynamic> encode() => {
    'data': {
      'to': to,
      'number': number,
      'ok': accepted,
      'owner': owner,
      'message': message,
      'game': gameId,
      'sounds': sounds,
      'hand': hand,
      'seen': seen,
    },
  };

  static List<String> _strings(Object? value) => [
    if (value is List)
      for (final v in value)
        if (v is String) v,
  ];

  static List<int> _numbers(Object? value) => [
    if (value is List)
      for (final v in value)
        if (v is num) v.toInt(),
  ];
}

/// Treść wiadomości. Wysłana przez REST przychodzi o poziom głębiej.
Map<String, dynamic> pilotData(Map<String, dynamic> raw) {
  final data = raw['data'];
  if (data is Map) return Map<String, dynamic>.from(data);
  final inner = raw['payload'];
  if (inner is Map) return pilotData(Map<String, dynamic>.from(inner));
  return const {};
}

/// Kody sesji bez znaków, które łatwo pomylić (0/O, 1/I).
class PilotCode {
  const PilotCode._();

  static const _letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const length = 6;

  static String create(Random random, [int size = length]) => [
    for (var i = 0; i < size; i++) _letters[random.nextInt(_letters.length)],
  ].join();

  /// Wpisany kod w poprawnej postaci albo null.
  static String? clean(String? text) {
    final code = (text ?? '').toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (code.length != length) return null;
    return code.split('').every(_letters.contains) ? code : null;
  }

  static String link(String webUrl, String code) {
    final base = webUrl.endsWith('/')
        ? webUrl.substring(0, webUrl.length - 1)
        : webUrl;
    return '$base/#/pilot?kod=$code';
  }
}
