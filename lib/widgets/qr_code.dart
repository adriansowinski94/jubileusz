import 'package:barcode/barcode.dart';
import 'package:material_ui/material_ui.dart';

/// Kod QR na białym tle (z marginesem, którego wymagają aparaty).
class QrCode extends StatelessWidget {
  const QrCode({super.key, required this.data, this.size = 260});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Kod QR: $data',
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.08),
        color: Colors.white,
        child: CustomPaint(painter: _QrPainter(data)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.data);

  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    // Bez wygładzania, żeby między kwadratami nie było jasnych linii.
    final paint = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    final code = Barcode.qrCode(
      errorCorrectLevel: BarcodeQRCorrectionLevel.medium,
    );
    final parts = code.make(data, width: size.width, height: size.height);
    for (final part in parts) {
      if (part is BarcodeBar && part.black) {
        canvas.drawRect(
          Rect.fromLTWH(part.left, part.top, part.width, part.height),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate.data != data;
}
