import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/timeline.dart';

/// Przebieg turnieju: punkty obu graczy po kolejnych grach.
class ScoreChart extends StatelessWidget {
  const ScoreChart({
    super.key,
    required this.timeline,
    required this.color1,
    required this.color2,
  });

  final Timeline timeline;
  final Color color1;
  final Color color2;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Wykres punktów po ${timeline.games} grach: '
          '${timeline.p1.last} do ${timeline.p2.last}',
      child: SizedBox(
        height: 260,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) => CustomPaint(
            painter: _ChartPainter(timeline, color1, color2, progress),
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter(this.timeline, this.color1, this.color2, this.progress);

  final Timeline timeline;
  final Color color1;
  final Color color2;
  final double progress;

  static const _left = 36.0;
  static const _bottom = 28.0;
  static const _top = 12.0;
  static const _right = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - _left - _right;
    final height = size.height - _top - _bottom;
    if (width <= 0 || height <= 0 || timeline.games == 0) return;

    final step = _niceStep(timeline.top);
    final top = max(step, (timeline.top / step).ceil() * step);
    double x(num game) => _left + width * game / timeline.games;
    double y(num points) => _top + height * (1 - points / top);

    final grid = Paint()
      ..color = AppColors.textMuted.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    for (var points = 0; points <= top; points += step) {
      canvas.drawLine(
        Offset(_left, y(points)),
        Offset(size.width - _right, y(points)),
        grid,
      );
      _label(canvas, '$points', Offset(_left - 8, y(points)), right: true);
    }
    final every = max(1, (timeline.games / 13).ceil());
    for (var game = every; game <= timeline.games; game += every) {
      _label(canvas, '$game', Offset(x(game), size.height - _bottom + 14));
    }

    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(0, 0, _left + (width + _right) * progress, size.height),
      );
    _line(canvas, timeline.p1, color1, x, y);
    _line(canvas, timeline.p2, color2, x, y);
    canvas.restore();
  }

  void _line(
    Canvas canvas,
    List<int> points,
    Color color,
    double Function(num) x,
    double Function(num) y,
  ) {
    final path = Path()..moveTo(x(0), y(0));
    for (var i = 1; i < points.length; i++) {
      path.lineTo(x(i), y(points[i]));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(x(points.length - 1), y(points.last)),
      6,
      Paint()..color = color,
    );
  }

  void _label(Canvas canvas, String text, Offset at, {bool right = false}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      at -
          Offset(right ? painter.width : painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }

  /// Odstęp linii tak, żeby było ich najwyżej kilka.
  static int _niceStep(int top) {
    for (final step in [1, 2, 5, 10, 20]) {
      if (top / step <= 6) return step;
    }
    return 50;
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.timeline != timeline ||
      oldDelegate.color1 != color1 ||
      oldDelegate.color2 != color2;
}
