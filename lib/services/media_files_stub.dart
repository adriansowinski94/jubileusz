import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// Przeglądarka: apka działa bez mediów.
bool get mediaSupported => false;

Future<Map<String, String>> scanMediaFolder(String folder) async => const {};

List<String> defaultMediaFolders() => const [];

VideoPlayerController openMediaFile(String path) =>
    throw UnsupportedError('Media działają tylko w wersji Windows.');

ImageProvider mediaImage(String path) =>
    throw UnsupportedError('Media działają tylko w wersji Windows.');
