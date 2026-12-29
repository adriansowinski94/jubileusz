/// Nazwy plików mediów jednej gry (folder `media` poza repo).
/// Baza może je nadpisać; bez wpisu decyduje numer gry, np. `tlo26.jpg`.
class GameMedia {
  const GameMedia({
    required this.intro,
    required this.background,
    required this.photo,
    required this.beat,
  });

  factory GameMedia.forGame(int id, Map<String, String> saved) => GameMedia(
    intro: saved['video'] ?? 'intro$id.mp4',
    background: saved['bg'] ?? 'tlo$id.jpg',
    photo: saved['photo'] ?? 'gra_$id.jpg',
    beat: saved['beat'] ?? 'beat$id.mp3',
  );

  final String intro;
  final String background;
  final String photo;
  final String beat;

  List<String> get all => [intro, background, photo, beat];
}

/// Dźwięki wydarzeń. Pierwszy znaleziony plik z listy wygrywa.
class Sfx {
  const Sfx._();

  static const start = ['start.mp3'];
  static const joker = ['joker.mp3'];
  static const result = ['jingiel.mp3'];
  static const streak = ['fire.mp3', 'kutafon.mp3'];
  static const halftime = ['przerwa.mp3'];
  static const card = ['karta.mp3', 'kop.mp3'];
  static const champion = ['fanfary.mp3'];
}

/// Przyciski soundboardu: podpis i plik.
const List<(String, String)> soundboardSounds = [
  ('Walduś', 'waldus.mp3'),
  ('Paździoch', 'pazdzioch.mp3'),
  ('Kop', 'kop.mp3'),
  ('Ferdek', 'kutafon.mp3'),
  ('Kurde', 'kurde.mp3'),
  ('Kurde 2', 'kurde2.mp3'),
  ('Boczek', 'boczek.mp3'),
  ('Jingiel', 'jingiel.mp3'),
  ('Piosenka', 'piosenka.mp3'),
  ('Dupa', 'dupa.mp3'),
  ('Koniec', 'koniec.mp3'),
];

final _aiClip = RegExp(r'^ai(\d+)\.mp4$', caseSensitive: false);

/// Filmy AI (`ai1.mp4`, `ai2.mp4`…) w kolejności numerów.
List<String> aiClipNames(Iterable<String> files) {
  int number(String name) =>
      int.parse(_aiClip.firstMatch(name)!.group(1) ?? '0');
  return files.where(_aiClip.hasMatch).toList()
    ..sort((a, b) => number(a).compareTo(number(b)));
}
