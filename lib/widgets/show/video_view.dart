import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../services/media_files.dart';

/// Film na pełnym ekranie. Koniec, błąd albo „Pomiń” wywołują [onDone] raz.
class VideoView extends StatefulWidget {
  const VideoView({
    super.key,
    required this.path,
    required this.volume,
    required this.onDone,
  });

  final String path;
  final double volume;
  final VoidCallback onDone;

  @override
  State<VideoView> createState() => _VideoViewState();
}

class _VideoViewState extends State<VideoView> {
  late final VideoPlayerController _player;
  bool _ready = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _player = openMediaFile(widget.path);
    unawaited(_play());
  }

  Future<void> _play() async {
    try {
      await _player.initialize().timeout(const Duration(seconds: 8));
      if (!mounted) return;
      if (!_player.value.isInitialized) {
        _finish();
        return;
      }
      _player.addListener(_onChange);
      await _player.setVolume(widget.volume);
      if (!mounted) return;
      setState(() => _ready = true);
      await _player.play();
    } catch (_) {
      _finish();
    }
  }

  void _onChange() {
    final value = _player.value;
    if (value.isCompleted || value.hasError) _finish();
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _player.removeListener(_onChange);
    // Błąd otwarcia pliku wraca też przy zamykaniu – już go obsłużyliśmy.
    unawaited(_player.dispose().catchError((Object _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        children: [
          if (_ready)
            Center(
              child: AspectRatio(
                aspectRatio: _player.value.aspectRatio,
                child: VideoPlayer(_player),
              ),
            ),
          Positioned(
            right: 24,
            bottom: 24,
            child: FilledButton.icon(
              onPressed: _finish,
              icon: const Icon(Icons.skip_next),
              label: const Text('POMIŃ (Esc)'),
            ),
          ),
        ],
      ),
    );
  }
}
