import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/grenzi_theme.dart';
import 'grenzi_animated_mascot.dart';

/// Kurzes Intro-Overlay beim App-Start.
/// Läuft ca. 2,9 Sekunden, wischt/blinzelt und lässt sich per Tap überspringen.
class GrenziSplashOverlay extends StatefulWidget {
  final VoidCallback onFinished;
  final Duration duration;

  const GrenziSplashOverlay({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 2900),
  });

  @override
  State<GrenziSplashOverlay> createState() => _GrenziSplashOverlayState();
}

class _GrenziSplashOverlayState extends State<GrenziSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finish();
      }
    });
    _controller.forward();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onFinished();
  }

  void _skip() {
    if (_finished) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          // Gesamt-Overlay: sanft ein- und ausblenden
          final double overlayOpacity = t < 0.12
              ? Curves.easeOut.transform(t / 0.12)
              : t > 0.85
                  ? 1 - Curves.easeIn.transform((t - 0.85) / 0.15)
                  : 1.0;
          // Maskottchen: reinpoppen + leichtes Winken
          final double mascotIn = Curves.easeOutBack.transform((t / 0.3).clamp(0.0, 1.0));
          final double wave = math.sin((t * 9) * math.pi) * 0.045 * (1 - t);
          // Spruch: sofort sichtbar, sanft nach oben schieben
          final double textIn = Curves.easeOut.transform(((t - 0.05) / 0.3).clamp(0.0, 1.0));

          return Opacity(
            opacity: overlayOpacity.clamp(0.0, 1.0),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFFF7ED), Color(0xFFF3F5F8)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Opacity(
                          opacity: mascotIn.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: mascotIn.clamp(0.0, 1.2),
                            child: Transform.rotate(
                              angle: wave,
                              alignment: Alignment.bottomCenter,
                              child: const GrenziAnimatedMascot(
                                baseAsset: 'assets/grenzi_welcome.png',
                                altFrameAsset: 'assets/grenzi_welcome_blink.png',
                                height: 190,
                                altInterval: Duration(milliseconds: 900),
                                altDuration: Duration(milliseconds: 220),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Opacity(
                          opacity: textIn.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, 14 * (1 - textIn)),
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: GrenziTheme.ink,
                                  height: 1.2,
                                ),
                                children: const [
                                  TextSpan(text: 'Tanken, sparen, rüber –\n'),
                                  TextSpan(
                                    text: 'alles im Blick.',
                                    style: TextStyle(color: GrenziTheme.orange),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
