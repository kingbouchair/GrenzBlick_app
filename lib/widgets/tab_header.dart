import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/grenzi_theme.dart';

/// Einheitlicher Kopfbereich für alle Tabs: Titel, Untertitel, Maskottchen.
class TabHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String asset;
  final double assetHeight;
  final Widget? action;

  const TabHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.asset,
    this.assetHeight = 68,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: GrenziTheme.ink,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: GrenziTheme.secondaryText,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        if (action != null) action!,
        const SizedBox(width: 4),
        Image.asset(asset, height: assetHeight, fit: BoxFit.contain),
      ],
    );
  }
}
