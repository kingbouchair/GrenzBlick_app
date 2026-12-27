import 'package:flutter/material.dart';
import '../theme/grenzi_theme.dart';

class GrenziBagIcon extends StatelessWidget {
  final double size;
  const GrenziBagIcon({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(size, size), painter: _BagPainter());
  }
}

class _BagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = GrenziTheme.orange;
    final stroke = Paint()
      ..color = GrenziTheme.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.2, size.height * 0.3, size.width * 0.6, size.height * 0.56),
      const Radius.circular(6),
    );
    canvas.drawRRect(body, fill);
    canvas.drawRRect(body, stroke);

    final handle = Path()
      ..moveTo(size.width * 0.36, size.height * 0.3)
      ..cubicTo(
        size.width * 0.36,
        size.height * 0.1,
        size.width * 0.64,
        size.height * 0.1,
        size.width * 0.64,
        size.height * 0.3,
      );
    canvas.drawPath(handle, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class GrenziFoodIcon extends StatelessWidget {
  final double size;
  const GrenziFoodIcon({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(size, size), painter: _FoodPainter());
  }
}

class _FoodPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = GrenziTheme.orange;
    final stroke = Paint()
      ..color = GrenziTheme.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Bottle on the right
    final bottle = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.62, size.height * 0.34, size.width * 0.2, size.height * 0.5),
      const Radius.circular(4),
    );
    canvas.drawRRect(bottle, fill);
    canvas.drawRRect(bottle, stroke);
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.67, size.height * 0.16, size.width * 0.1, size.height * 0.18),
      stroke,
    );

    // Steak / meat oval on the left
    final meat = Rect.fromLTWH(size.width * 0.14, size.height * 0.44, size.width * 0.42, size.height * 0.32);
    canvas.drawOval(meat, fill);
    canvas.drawOval(meat, stroke);
    canvas.drawCircle(Offset(size.width * 0.28, size.height * 0.6), size.width * 0.05, Paint()..color = GrenziTheme.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class GrenziClockFlagIcon extends StatelessWidget {
  final double size;
  const GrenziClockFlagIcon({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(size, size), painter: _ClockFlagPainter());
  }
}

class _ClockFlagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = GrenziTheme.orange;
    final stroke = Paint()
      ..color = GrenziTheme.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final clockCenter = Offset(size.width * 0.34, size.height * 0.52);
    final clockRadius = size.width * 0.24;
    canvas.drawCircle(clockCenter, clockRadius, fill);
    canvas.drawCircle(clockCenter, clockRadius, stroke);

    canvas.drawLine(clockCenter, Offset(clockCenter.dx, clockCenter.dy - clockRadius * 0.55), stroke);
    canvas.drawLine(clockCenter, Offset(clockCenter.dx + clockRadius * 0.45, clockCenter.dy + clockRadius * 0.2), stroke);

    // Flag on the right
    final poleX = size.width * 0.66;
    canvas.drawLine(Offset(poleX, size.height * 0.22), Offset(poleX, size.height * 0.8), stroke);
    final flag = Path()
      ..moveTo(poleX, size.height * 0.24)
      ..lineTo(size.width * 0.9, size.height * 0.32)
      ..lineTo(poleX, size.height * 0.44)
      ..close();
    canvas.drawPath(flag, fill);
    canvas.drawPath(flag, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
