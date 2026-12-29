import 'package:shared_preferences/shared_preferences.dart';

/// Ustawienia tego urządzenia (nie trafiają do bazy).
class SettingsStore {
  const SettingsStore(this._prefs);

  // To samo API co sesja logowania Supabase. Nowsze (Async/WithCache) ma na
  // Windowsie osobną pamięć tego samego pliku i kasowałoby logowanie.
  final SharedPreferences? _prefs;

  static const _folder = 'media_folder';
  static const _music = 'volume_music';
  static const _sound = 'volume_sound';
  static const _video = 'volume_video';
  static const _intro = 'auto_intro';
  static const _clips = 'ai_clips';

  /// Uszkodzony plik ustawień nie może zablokować startu apki.
  static Future<SettingsStore> load() async {
    try {
      return SettingsStore(await SharedPreferences.getInstance());
    } catch (_) {
      return const SettingsStore(null);
    }
  }

  /// Drobne wartości poza [AppSettings], np. kod pilota.
  String? text(String key) => _prefs?.getString(key);

  /// Zapisuje [value]; null usuwa wpis.
  Future<void> setText(String key, String? value) async {
    if (value == null) {
      await _prefs?.remove(key);
    } else {
      await _prefs?.setString(key, value);
    }
  }

  AppSettings read() {
    const defaults = AppSettings();
    final prefs = _prefs;
    if (prefs == null) return defaults;
    return AppSettings(
      mediaFolder: prefs.getString(_folder),
      musicVolume: prefs.getDouble(_music) ?? defaults.musicVolume,
      soundVolume: prefs.getDouble(_sound) ?? defaults.soundVolume,
      videoVolume: prefs.getDouble(_video) ?? defaults.videoVolume,
      autoIntro: prefs.getBool(_intro) ?? defaults.autoIntro,
      aiClips: prefs.getBool(_clips) ?? defaults.aiClips,
    );
  }

  Future<void> write(AppSettings settings) async {
    final prefs = _prefs;
    if (prefs == null) return;
    final folder = settings.mediaFolder;
    if (folder != null) await prefs.setString(_folder, folder);
    await prefs.setDouble(_music, settings.musicVolume);
    await prefs.setDouble(_sound, settings.soundVolume);
    await prefs.setDouble(_video, settings.videoVolume);
    await prefs.setBool(_intro, settings.autoIntro);
    await prefs.setBool(_clips, settings.aiClips);
  }
}

class AppSettings {
  const AppSettings({
    this.mediaFolder,
    this.musicVolume = 0.35,
    this.soundVolume = 0.9,
    this.videoVolume = 0.9,
    this.autoIntro = true,
    this.aiClips = true,
  });

  final String? mediaFolder;
  final double musicVolume;
  final double soundVolume;
  final double videoVolume;

  /// Intro samo rusza po wejściu w następną grę.
  final bool autoIntro;

  /// Filmy AI pomiędzy grami.
  final bool aiClips;

  AppSettings copyWith({
    String? mediaFolder,
    double? musicVolume,
    double? soundVolume,
    double? videoVolume,
    bool? autoIntro,
    bool? aiClips,
  }) => AppSettings(
    mediaFolder: mediaFolder ?? this.mediaFolder,
    musicVolume: musicVolume ?? this.musicVolume,
    soundVolume: soundVolume ?? this.soundVolume,
    videoVolume: videoVolume ?? this.videoVolume,
    autoIntro: autoIntro ?? this.autoIntro,
    aiClips: aiClips ?? this.aiClips,
  );
}
