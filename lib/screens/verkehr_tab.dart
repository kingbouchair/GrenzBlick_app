import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/grenzi_theme.dart';

class VerkehrTab extends StatelessWidget {
  const VerkehrTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text(
          'Verkehr',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: GrenziTheme.ink,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.05,
          children: [
            _buildCard(Icons.traffic_rounded, 'Grenzübergänge\nLive-Status'),
            _buildCard(Icons.warning_amber_rounded, 'Stau-Melder\nHochrhein'),
          ],
        ),
      ],
    );
  }

  Widget _buildCard(IconData icon, String title) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GrenziTheme.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: GrenziTheme.cardShadow,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: GrenziTheme.orange),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: GrenziTheme.ink,
            ),
          ),
        ],
      ),
    );
  }
}
