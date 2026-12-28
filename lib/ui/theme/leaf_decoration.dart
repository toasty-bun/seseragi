import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'soft_theme.dart';

/// A small leaf, for decoration only: hidden from screen readers and
/// transparent to touches.
class LeafDecoration extends StatelessWidget {
  const LeafDecoration({super.key, this.size = 40, this.angleDegrees = 20});

  final double size;
  final double angleDegrees;

  @override
  Widget build(BuildContext context) {
    final palette = softOf(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Transform.rotate(
          angle: angleDegrees * math.pi / 180,
          child: CustomPaint(
            size: Size.square(size),
            painter: _LeafPainter(fill: palette.leaf, vein: palette.bg),
          ),
        ),
      ),
    );
  }
}

class _LeafPainter extends CustomPainter {
  _LeafPainter({required this.fill, required this.vein});

  final Color fill;
  final Color vein;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 40;
    final leaf = Path()
      ..moveTo(6 * s, 34 * s)
      ..cubicTo(6 * s, 14 * s, 18 * s, 4 * s, 36 * s, 4 * s)
      ..cubicTo(36 * s, 22 * s, 26 * s, 34 * s, 6 * s, 34 * s)
      ..close();
    canvas.drawPath(leaf, Paint()..color = fill);

    final midrib = Path()
      ..moveTo(6 * s, 34 * s)
      ..cubicTo(14 * s, 24 * s, 22 * s, 16 * s, 32 * s, 8 * s);
    canvas.drawPath(
      midrib,
      Paint()
        ..color = vein
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * s,
    );
  }

  @override
  bool shouldRepaint(_LeafPainter old) => old.fill != fill || old.vein != vein;
}
