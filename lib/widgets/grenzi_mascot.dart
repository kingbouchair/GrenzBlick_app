import 'package:flutter/material.dart';
import '../theme/grenzi_theme.dart';

class GrenziMascot extends StatefulWidget {
  final double size;
  const GrenziMascot({super.key, this.size = 104});

  @override
  State<GrenziMascot> createState() => _GrenziMascotState();
}

class _GrenziMascotState extends State<GrenziMascot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _bob;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _bob = Tween<double>(begin: -2.5, end: 2.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _bob.value),
          child: child,
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.asset(
          'assets/images/grenzi_lynx.png',
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _LynxPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final furMain = Paint()..color = const Color(0xFFE89B54);
    final furLight = Paint()..color = const Color(0xFFFFF3E6);
    final furDark = Paint()..color = const Color(0xFF4A2C18);
    final scarfPaint = Paint()..color = GrenziTheme.orange;
    final outline = Paint()
      ..color = GrenziTheme.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Ears
    final leftEar = Path()
      ..moveTo(w * 0.22, h * 0.36)
      ..lineTo(w * 0.16, h * 0.08)
      ..lineTo(w * 0.38, h * 0.24)
      ..close();
    final rightEar = Path()
      ..moveTo(w * 0.78, h * 0.36)
      ..lineTo(w * 0.84, h * 0.08)
      ..lineTo(w * 0.62, h * 0.24)
      ..close();

    canvas.drawPath(leftEar, furMain);
    canvas.drawPath(leftEar, outline);
    canvas.drawPath(rightEar, furMain);
    canvas.drawPath(rightEar, outline);

    // Ear tufts
    canvas.drawLine(Offset(w * 0.16, h * 0.08), Offset(w * 0.13, h * 0.02), outline..strokeWidth = 2.6);
    canvas.drawLine(Offset(w * 0.84, h * 0.08), Offset(w * 0.87, h * 0.02), outline..strokeWidth = 2.6);
    outline.strokeWidth = 2.2;

    // Head
    final headRect = Rect.fromCenter(center: Offset(w * 0.5, h * 0.48), width: w * 0.62, height: h * 0.52);
    canvas.drawOval(headRect, furMain);
    canvas.drawOval(headRect, outline);

    // Cheeks / muzzle
    final muzzle = Rect.fromCenter(center: Offset(w * 0.5, h * 0.58), width: w * 0.36, height: h * 0.24);
    canvas.drawOval(muzzle, furLight);

    // Eyes
    canvas.drawCircle(Offset(w * 0.38, h * 0.44), w * 0.055, furDark);
    canvas.drawCircle(Offset(w * 0.62, h * 0.44), w * 0.055, furDark);
    canvas.drawCircle(Offset(w * 0.365, h * 0.425), w * 0.018, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(w * 0.605, h * 0.425), w * 0.018, Paint()..color = Colors.white);

    // Nose & smile
    final nose = Path()
      ..moveTo(w * 0.46, h * 0.53)
      ..lineTo(w * 0.54, h * 0.53)
      ..lineTo(w * 0.50, h * 0.58)
      ..close();
    canvas.drawPath(nose, furDark);

    final smile = Path()
      ..moveTo(w * 0.43, h * 0.62)
      ..quadraticBezierTo(w * 0.50, h * 0.67, w * 0.57, h * 0.62);
    canvas.drawPath(smile, outline);

    // Orange scarf
    final scarf = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.70, w * 0.52, h * 0.16),
      const Radius.circular(10),
    );
    canvas.drawRRect(scarf, scarfPaint);
    canvas.drawRRect(scarf, outline);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
