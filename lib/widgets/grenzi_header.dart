import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/grenzi_theme.dart';

class MountainPeaksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = GrenziTheme.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.85)
      ..lineTo(size.width * 0.34, size.height * 0.32)
      ..lineTo(size.width * 0.50, size.height * 0.62)
      ..lineTo(size.width * 0.68, size.height * 0.14)
      ..lineTo(size.width * 0.92, size.height * 0.85);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class GrenziHeader extends StatelessWidget {
  final double logoSize;
  const GrenziHeader({super.key, this.logoSize = 32});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: GrenziTheme.white,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        bottom: 12,
        left: 20,
        right: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(logoSize * 1.9, logoSize * 0.8),
            painter: MountainPeaksPainter(),
          ),
          const SizedBox(height: 2),
          RichText(
            text: TextSpan(
              style: GoogleFonts.plusJakartaSans(
                fontSize: logoSize,
                fontWeight: FontWeight.w800,
                color: GrenziTheme.ink,
                height: 1.0,
                letterSpacing: -0.5,
              ),
              children: const [
                TextSpan(text: 'grenzi'),
                TextSpan(
                  text: '.',
                  style: TextStyle(color: GrenziTheme.orange),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Auf beiden Seiten zuhause.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: GrenziTheme.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}
