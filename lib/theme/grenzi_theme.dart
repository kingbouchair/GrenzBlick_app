import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GrenziTheme {
  static const Color white = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF3F5F8);
  static const Color orange = Color(0xFFF97316);
  static const Color ink = Color(0xFF0F172A);
  static const Color secondaryText = Color(0xFF64748B);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color green = Color(0xFF10B981);
  static const Color red = Color(0xFFDC2626);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: ink.withOpacity(0.05),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  static ThemeData get lightTheme => ThemeData.light().copyWith(
        scaffoldBackgroundColor: background,
        primaryColor: orange,
        colorScheme: const ColorScheme.light(
          primary: orange,
          secondary: green,
          surface: white,
        ),
        cardColor: white,
        textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.light().textTheme).apply(
          bodyColor: ink,
          displayColor: ink,
        ),
      );
}
