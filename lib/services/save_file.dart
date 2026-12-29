import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';

/// Android nie ma okna „Zapisz jako” – tam plików nie zapisujemy.
bool get canSaveFiles =>
    kIsWeb || defaultTargetPlatform != TargetPlatform.android;

/// Pyta o miejsce i zapisuje plik (w przeglądarce: pobiera go).
/// [content] liczymy dopiero po wyborze miejsca. False = okno zamknięte.
Future<bool> saveFile({
  required String name,
  required String extension,
  required String mimeType,
  required Future<Uint8List> Function() content,
}) async {
  final location = await getSaveLocation(
    suggestedName: name,
    acceptedTypeGroups: [
      XTypeGroup(label: extension.toUpperCase(), extensions: [extension]),
    ],
  );
  if (location == null) return false;
  final path = location.path;
  // Okno zapisu Windows nie zawsze dopisuje rozszerzenie.
  final target = path.isEmpty || path.toLowerCase().endsWith('.$extension')
      ? path
      : '$path.$extension';
  await XFile.fromData(
    await content(),
    mimeType: mimeType,
    name: name,
  ).saveTo(target);
  return true;
}
