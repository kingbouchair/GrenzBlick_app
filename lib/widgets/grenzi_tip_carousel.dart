import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/grenzi_theme.dart';
import 'grenzi_animated_mascot.dart';

class GrenziTipCarousel extends StatefulWidget {
  const GrenziTipCarousel({super.key});

  @override
  State<GrenziTipCarousel> createState() => _GrenziTipCarouselState();
}

class _GrenziTipCarouselState extends State<GrenziTipCarousel> {
  late final PageController _controller;
  int _currentPage = 0;
  Timer? _autoPlayTimer;
  static const Duration _autoPlayInterval = Duration(milliseconds: 4200);
  static const Duration _slideDuration = Duration(milliseconds: 450);

  final List<Map<String, String>> _tips = const [
    {
      'title': 'Fremdwährung-Falle!',
      'text': 'Zahl am Terminal immer in Landeswährung (DE €, CH CHF) – nie umrechnen lassen!',
      'asset': 'assets/grenzi_tanken.png',
    },
    {
      'title': 'Beste Tankzeit in DE',
      'text': 'In DE tankst du abends (19–22 Uhr) meist spürbar günstiger als morgens.',
      'asset': 'assets/grenzi_tanken.png',
    },
    {
      'title': 'Reservekanister-Regel',
      'text': 'Der Tankinhalt ist abgabenfrei. Im Reservekanister sind bis 25 Liter Treibstoff zollfrei.',
      'asset': 'assets/grenzi_tanken.png',
    },
    {
      'title': 'Super E5 = Bleifrei 95',
      'text': 'E5 (DE) und Bleifrei 95 (CH) sind dasselbe. Vergleiche den Preis in deiner Währung!',
      'asset': 'assets/grenzi_tanken.png',
    },
    {
      'title': 'Grüner Zettel',
      'text': 'Ausfuhrschein (ab 50 €) beim deutschen Zoll abstempeln – gibt die MwSt. zurück!',
      'asset': 'assets/grenzi_zoll.png',
    },
    {
      'title': 'Freigrenzen im Blick',
      'text': 'Fleisch, Alkohol & Tabak haben eigene Limits – kurz im Waren-Check prüfen.',
      'asset': 'assets/grenzi_zoll.png',
    },
    {
      'title': 'Kassenbon aufbewahren',
      'text': 'Bon für die MwSt.-Erstattung direkt auf dem Rückweg stempeln lassen.',
      'asset': 'assets/grenzi_angebote.png',
    },
    {
      'title': 'Rushhour meiden',
      'text': 'Freitags & samstags staut es sich an den Brücken – Stau-Tab checken!',
      'asset': 'assets/grenzi_verkehr.png',
    },
  ];

  @override
  void initState() {
    super.initState();
    // Zufälliger Start-Tipp, damit nicht immer derselbe Tipp zuerst kommt.
    _currentPage = Random().nextInt(_tips.length);
    _controller = PageController(initialPage: _currentPage);
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = Timer.periodic(_autoPlayInterval, (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_currentPage + 1) % _tips.length;
      _controller.animateToPage(
        next,
        duration: _slideDuration,
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: GrenziTheme.white,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Column(
        children: [
          SizedBox(
            height: 152,
            child: PageView.builder(
              controller: _controller,
              itemCount: _tips.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
                // Nach manuellem Swipen den Auto-Timer neu starten.
                _startAutoPlay();
              },
              itemBuilder: (context, index) {
                final tip = _tips[index];
                final asset = tip['asset']!;
                final isTippArt = asset == 'assets/grenzi_tipp.png';
                return Padding(
                  padding: const EdgeInsets.only(top: 22),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Gradient Card Background
                      Container(
                        width: double.infinity,
                        height: 120,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF74B9FF), Color(0xFFFDBA74), Color(0xFFFB923C)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          boxShadow: GrenziTheme.cardShadow,
                        ),
                      ),
                      Positioned(
                        left: 4,
                        top: -16,
                        child: GrenziAnimatedMascot(
                          baseAsset: asset,
                          altFrameAsset: isTippArt ? 'assets/grenzi_tipp_wink.png' : null,
                          altDuration: const Duration(milliseconds: 380),
                          height: 136,
                        ),
                      ),
                      // White Speech Bubble with 1.5px dark border
                      Positioned(
                        left: 128,
                        right: 12,
                        top: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: GrenziTheme.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: GrenziTheme.ink, width: 1.5),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tip['title']!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: GrenziTheme.ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                tip['text']!,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: GrenziTheme.ink,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          // Pagination dots
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: List.generate(_tips.length, (index) {
              final active = index == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: active ? 7 : 5,
                height: active ? 7 : 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? GrenziTheme.orange : const Color(0xFFCBD5E1),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
