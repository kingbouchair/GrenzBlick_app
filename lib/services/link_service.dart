import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Öffnet Links zuverlässig im externen Browser (auch auf Android).
/// Gibt false zurück, wenn das Öffnen fehlschlägt.
class LinkService {
  static Future<bool> open(String url) async {
    try {
      final uri = Uri.parse(url);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (ok) return true;
      // Zweiter Versuch: Standard-Launch-Modus
      return await launchUrl(uri);
    } catch (e) {
      debugPrint('Link konnte nicht geöffnet werden: $e');
      return false;
    }
  }

  static Future<bool> openWithFeedback(BuildContext context, String url) async {
    final ok = await open(url);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Link konnte nicht geöffnet werden. Ist ein Browser installiert?'),
        ),
      );
    }
    return ok;
  }
}
