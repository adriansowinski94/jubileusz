import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/media_names.dart';
import '../services/media_files.dart';
import 'settings_provider.dart';

/// Znalezione pliki mediów.
class MediaLibrary {
  const MediaLibrary(this.folder, this._files);

  final String folder;
  final Map<String, String> _files;

  int get count => _files.length;

  /// Ścieżka pliku albo null. Wielkość liter nie ma znaczenia.
  String? path(String name) => _files[name.toLowerCase()];

  /// Pierwszy istniejący plik z listy.
  String? firstOf(List<String> names) {
    for (final name in names) {
      final found = path(name);
      if (found != null) return found;
    }
    return null;
  }

  List<String> get aiClips => [
    for (final name in aiClipNames(_files.keys)) ?path(name),
  ];

  List<String> missing(GameMedia media) => [
    for (final name in media.all)
      if (path(name) == null) name,
  ];
}

/// Media tego komputera. Null = brak folderu, apka działa bez nich.
final mediaLibraryProvider = FutureProvider<MediaLibrary?>((ref) async {
  if (!mediaSupported) return null;
  final saved = ref.watch(settingsProvider.select((s) => s.mediaFolder));
  final store = ref.watch(settingsStoreProvider);
  for (final folder in [?saved, ...defaultMediaFolders()]) {
    final files = await scanMediaFolder(folder);
    if (files.isEmpty) continue;
    if (folder != saved) {
      // Znaleziony sam: zapamiętaj też dla wersji z instalatora.
      unawaited(store.write(store.read().copyWith(mediaFolder: folder)));
    }
    return MediaLibrary(folder, files);
  }
  return null;
});
