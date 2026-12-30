import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'soft_palette.dart';
import 'soft_theme.dart';

/// The small drawings that keep the leaf company.
enum Doodle { cup, moon, heart }

/// A small flat drawing for decoration only, like [LeafDecoration]: hidden
/// from screen readers and transparent to touches.
class DoodleDecoration extends StatelessWidget {
  const DoodleDecoration(
    this.doodle, {
    super.key,
    this.size = 36,
    this.angleDegrees = 0,
  });

  final Doodle doodle;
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
            painter: _DoodlePainter(doodle, palette),
          ),
        ),
      ),
    );
  }
}

class _DoodlePainter extends CustomPainter {
  _DoodlePainter(this.doodle, this.palette);

  final Doodle doodle;
  final SoftPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 40;
    switch (doodle) {
      case Doodle.cup:
        _cup(canvas, s);
      case Doodle.moon:
        _moon(canvas, s);
      case Doodle.heart:
        _heart(canvas, s);
    }
  }

  void _cup(Canvas canvas, double s) {
    final steam = Paint()
      ..color = palette.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(14 * s, 8 * s)
        ..cubicTo(12 * s, 11 * s, 16 * s, 12 * s, 14 * s, 15 * s)
        ..moveTo(20 * s, 6 * s)
        ..cubicTo(18 * s, 9 * s, 22 * s, 10 * s, 20 * s, 14 * s),
      steam,
    );

    final fill = Paint()..color = palette.cup;
    canvas.drawPath(
      Path()
        ..moveTo(7 * s, 18 * s)
        ..lineTo(29 * s, 18 * s)
        ..lineTo(29 * s, 25 * s)
        ..arcToPoint(
          Offset(20 * s, 34 * s),
          radius: Radius.circular(9 * s),
        )
        ..lineTo(16 * s, 34 * s)
        ..arcToPoint(
          Offset(7 * s, 25 * s),
          radius: Radius.circular(9 * s),
        )
        ..close(),
      fill,
    );
    canvas.drawPath(
      Path()
        ..moveTo(29 * s, 20 * s)
        ..lineTo(31.5 * s, 20 * s)
        ..arcToPoint(
          Offset(31.5 * s, 28 * s),
          radius: Radius.circular(4 * s),
        )
        ..lineTo(28 * s, 28 * s),
      Paint()
        ..color = palette.cup
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * s,
    );
    canvas.drawLine(
      Offset(10 * s, 22 * s),
      Offset(26 * s, 22 * s),
      Paint()
        ..color = palette.bg
        ..strokeWidth = 1.5 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  void _moon(Canvas canvas, double s) {
    final fill = Paint()..color = palette.gold;
    canvas.drawPath(
      Path()
        ..moveTo(26 * s, 6 * s)
        ..arcToPoint(
          Offset(34 * s, 31 * s),
          radius: Radius.circular(14 * s),
          clockwise: false,
        )
        ..arcToPoint(
          Offset(26 * s, 6 * s),
          radius: Radius.circular(12 * s),
        )
        ..close(),
      fill,
    );
    canvas.drawPath(
      Path()
        ..moveTo(33 * s, 8 * s)
        ..lineTo(34.3 * s, 11.2 * s)
        ..lineTo(37.5 * s, 12.5 * s)
        ..lineTo(34.3 * s, 13.8 * s)
        ..lineTo(33 * s, 17 * s)
        ..lineTo(31.7 * s, 13.8 * s)
        ..lineTo(28.5 * s, 12.5 * s)
        ..lineTo(31.7 * s, 11.2 * s)
        ..close(),
      fill,
    );
  }

  void _heart(Canvas canvas, double s) {
    canvas.drawPath(
      Path()
        ..moveTo(20 * s, 35 * s)
        ..cubicTo(6 * s, 25 * s, 4 * s, 14 * s, 11 * s, 9 * s)
        ..cubicTo(15 * s, 6.5 * s, 19 * s, 9 * s, 20 * s, 12.5 * s)
        ..cubicTo(21 * s, 9 * s, 25 * s, 6.5 * s, 29 * s, 9 * s)
        ..cubicTo(36 * s, 14 * s, 34 * s, 25 * s, 20 * s, 35 * s)
        ..close(),
      Paint()..color = palette.blush,
    );
  }

  @override
  bool shouldRepaint(_DoodlePainter old) =>
      old.doodle != doodle || old.palette != palette;
}
