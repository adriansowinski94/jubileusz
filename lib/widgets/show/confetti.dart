import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Konfetti spadające przez kilka sekund. Nie blokuje kliknięć.
class Confetti extends StatefulWidget {
  const Confetti({super.key, required this.colors});

  final List<Color> colors;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Piece> _pieces;

  @override
  void initState() {
    super.initState();
    final random = Random();
    final colors = [...widget.colors, AppColors.gold, Colors.white];
    _pieces = [
      for (var i = 0; i < 180; i++)
        _Piece(
          x: random.nextDouble(),
          delay: random.nextDouble() * 0.5,
          sway: random.nextDouble() * 2 * pi,
          spin: (random.nextDouble() - 0.5) * 24,
          size: 6 + random.nextDouble() * 8,
          color: colors[i % colors.length],
        ),
    ];
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _ConfettiPainter(_controller, _pieces),
        size: Size.infinite,
      ),
    );
  }
}

class _Piece {
  const _Piece({
    required this.x,
    required this.delay,
    required this.sway,
    required this.spin,
    required this.size,
    required this.color,
  });

  final double x;
  final double delay;
  final double sway;
  final double spin;
  final double size;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress, this.pieces) : super(repaint: progress);

  final Animation<double> progress;
  final List<_Piece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final piece in pieces) {
      final t = (progress.value - piece.delay) / 0.5;
      if (t <= 0 || t >= 1) continue;
      paint.color = piece.color;
      canvas
        ..save()
        ..translate(
          piece.x * size.width + sin(piece.sway + t * 9) * 28,
          -20 + t * (size.height + 40),
        )
        ..rotate(piece.sway + piece.spin * t)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.size,
            height: piece.size * 0.55,
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate.pieces != pieces;
}
