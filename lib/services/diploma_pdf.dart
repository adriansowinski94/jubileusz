import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'save_file.dart';

/// Zapisuje dyplom (gotowy obraz PNG) jako PDF A4 w poziomie.
Future<bool> saveDiplomaPdf(Uint8List png, String fileName) =>
    savePagesPdf([png], fileName, landscape: true);

/// Zapisuje obrazy PNG jako kolejne strony A4.
/// Zwraca false, gdy użytkownik zamknął okno zapisu.
Future<bool> savePagesPdf(
  List<Uint8List> pages,
  String fileName, {
  bool landscape = false,
}) => saveFile(
  name: fileName,
  extension: 'pdf',
  mimeType: 'application/pdf',
  content: () {
    final document = pw.Document();
    for (final png in pages) {
      document.addPage(
        pw.Page(
          pageFormat: landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (context) => pw.Center(child: pw.Image(pw.MemoryImage(png))),
        ),
      );
    }
    return document.save();
  },
);
