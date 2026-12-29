import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../services/media_files.dart';
import 'media_provider.dart';
import 'settings_provider.dart';

/// Dźwięki: jeden podkład w pętli i jeden efekt naraz.
/// Brak pliku albo błąd odtwarzania nigdy nie przerywa gry.
class SoundPlayer {
  SoundPlayer(this._ref);

  final Ref _ref;
  VideoPlayerController? _beat;
  VideoPlayerController? _effect;
  String? _beatPath;
  int _beatTicket = 0;
  int _effectTicket = 0;
  bool _ducked = false;
  bool _muted = false;

  MediaLibrary? get _library => _ref.read(mediaLibraryProvider).value;

  /// Odtwarza pierwszy istniejący plik z [names]. Przerywa poprzedni efekt.
  Future<void> effect(List<String> names) async {
    final path = _library?.firstOf(names);
    if (path == null) return;
    final ticket = ++_effectTicket;
    unawaited(_close(_effect));
    _effect = null;
    final player = await _open(path, _ref.read(settingsProvider).soundVolume);
    if (player == null) return;
    if (ticket != _effectTicket) return _close(player);
    _effect = player;
    await _quietly(player.play);
  }

  void stopEffect() {
    _effectTicket++;
    unawaited(_close(_effect));
    _effect = null;
  }

  /// Podkład gry w pętli; null = cisza.
  Future<void> beat(String? name) async {
    final path = name == null ? null : _library?.path(name);
    if (path == _beatPath) return;
    _beatPath = path;
    final ticket = ++_beatTicket;
    unawaited(_close(_beat));
    _beat = null;
    if (path == null) return;
    final player = await _open(path, _ref.read(settingsProvider).musicVolume);
    if (player == null) return;
    if (ticket != _beatTicket) return _close(player);
    _beat = player;
    await _quietly(() => player.setLooping(true));
    if (!_ducked && !_muted) await _quietly(player.play);
  }

  /// Wstrzymuje podkład na czas filmu.
  void duck(bool value) {
    if (_ducked == value) return;
    _ducked = value;
    _updateBeat();
  }

  /// Włącza i wyłącza podkład (klawisz M).
  void toggleMute() {
    _muted = !_muted;
    _updateBeat();
  }

  void _updateBeat() {
    final player = _beat;
    if (player == null) return;
    unawaited(_quietly(_ducked || _muted ? player.pause : player.play));
  }

  void setMusicVolume(double value) {
    final player = _beat;
    if (player != null) unawaited(_quietly(() => player.setVolume(value)));
  }

  void dispose() {
    _beatTicket++;
    stopEffect();
    unawaited(_close(_beat));
    _beat = null;
  }

  Future<VideoPlayerController?> _open(String path, double volume) async {
    final player = openMediaFile(path);
    try {
      await player.initialize();
      if (player.value.isInitialized) {
        await player.setVolume(volume);
        return player;
      }
    } catch (_) {
      // Uszkodzony albo nieobsługiwany plik.
    }
    await _close(player);
    return null;
  }

  Future<void> _close(VideoPlayerController? player) async {
    if (player != null) await _quietly(player.dispose);
  }

  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Dźwięk to dodatek.
    }
  }
}

final soundPlayerProvider = Provider<SoundPlayer>((ref) {
  final player = SoundPlayer(ref);
  ref
    ..listen(
      settingsProvider.select((s) => s.musicVolume),
      (_, volume) => player.setMusicVolume(volume),
    )
    ..onDispose(player.dispose);
  return player;
});
