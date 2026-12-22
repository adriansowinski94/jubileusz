import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Android nie ma okna „Zapisz jako” – tam dyplom tylko oglądamy.
bool get canSaveDiploma =>
    kIsWeb || defaultTargetPlatform != TargetPlatform.android;

/// Zapisuje dyplom (gotowy obraz PNG) jako PDF A4 w poziomie.
/// Zwraca false, gdy użytkownik zamknął okno zapisu.
Future<bool> saveDiplomaPdf(Uint8List png, String fileName) async {
  final location = await getSaveLocation(
    suggestedName: fileName,
    acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf']),
    ],
  );
  if (location == null) return false;

  final document = pw.Document()
    ..addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: pw.EdgeInsets.zero,
        build: (context) => pw.Center(child: pw.Image(pw.MemoryImage(png))),
      ),
    );
  final path = location.path;
  // Okno zapisu Windows nie zawsze dopisuje rozszerzenie.
  final target = path.isEmpty || path.toLowerCase().endsWith('.pdf')
      ? path
      : '$path.pdf';
  await XFile.fromData(
    await document.save(),
    mimeType: 'application/pdf',
    name: fileName,
  ).saveTo(target);
  return true;
}
