import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// Media są tylko na głównym ekranie (Windows).
bool get mediaSupported => Platform.isWindows;

/// Pliki z folderu: nazwa małymi literami → pełna ścieżka.
/// Brak folderu lub dostępu = pusta mapa.
Future<Map<String, String>> scanMediaFolder(String folder) async {
  try {
    final files = <String, String>{};
    await for (final entry in Directory(folder).list(followLinks: false)) {
      if (entry is! File) continue;
      final name = entry.path.split(Platform.pathSeparator).last;
      files[name.toLowerCase()] = entry.path;
    }
    return files;
  } on FileSystemException {
    return const {};
  }
}

/// Foldery `media` obok apki i w folderach nad nią (przy `flutter run`
/// to folder projektu).
List<String> defaultMediaFolders() {
  final folders = <String>[];
  var directory = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 6; i++) {
    folders.add('${directory.path}${Platform.pathSeparator}media');
    final parent = directory.parent;
    if (parent.path == directory.path) break;
    directory = parent;
  }
  return folders;
}

VideoPlayerController openMediaFile(String path) =>
    VideoPlayerController.file(File(path));

ImageProvider mediaImage(String path) => FileImage(File(path));
