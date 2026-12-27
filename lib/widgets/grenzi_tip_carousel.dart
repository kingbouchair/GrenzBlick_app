import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/grenzi_theme.dart';

class GrenziTipCarousel extends StatefulWidget {
  const GrenziTipCarousel({super.key});

  @override
  State<GrenziTipCarousel> createState() => _GrenziTipCarouselState();
}

class _GrenziTipCarouselState extends State<GrenziTipCarousel> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  final List<Map<String, String>> _tips = const [
    {
      'title': "Grenzi's Tipp:",
      'text': 'Denk an den „Grünen Zettel“ für die MwSt.-Rückerstattung!',
    },
    {
      'title': "Grenzi's Tipp:",
      'text': 'Am Kartenterminal immer in Landeswährung (EUR/CHF) zahlen!',
    },
    {
      'title': "Grenzi's Tipp:",
      'text': 'Pro Person sind 300 CHF Einkaufswert zollfrei in die Schweiz!',
    },
  ];

  @override
  void dispose() {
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
            height: 138,
            child: PageView.builder(
              controller: _controller,
              itemCount: _tips.length,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                final tip = _tips[index];
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Gradient Card Background
                      Container(
                        width: double.infinity,
                        height: 124,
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
                      // TODO: Replace grenzi_avatar.jpg with transparent assets/grenzi_cutout.png
                      // when cutout asset is available so the lynx ears pop cleanly above the card.
                      Positioned(
                        left: 10,
                        top: -8,
                        bottom: 4,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.asset(
                            'assets/images/grenzi_avatar.jpg',
                            width: 106,
                            height: 128,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      // White Speech Bubble with 1.5px dark border
                      Positioned(
                        left: 124,
                        right: 12,
                        top: 12,
                        bottom: 12,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_tips.length, (index) {
              final active = index == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 8 : 6,
                height: active ? 8 : 6,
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
