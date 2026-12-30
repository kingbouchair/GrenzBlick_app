import 'dart:convert';
import 'package:http/http.dart' as http;

/// Wandelt eine Postleitzahl (CH oder DE) in Koordinaten um.
/// Quelle: zippopotam.us (frei, ohne Schlüssel).
class PlzService {
  static Future<({double lat, double lng, String place})?> resolve(String plz) async {
    final cleaned = plz.trim();
    if (!RegExp(r'^\d{4,5}$').hasMatch(cleaned)) return null;
    // 4-stellig: zuerst Schweiz, dann Deutschland. 5-stellig: Deutschland.
    final countries = cleaned.length == 4 ? ['ch', 'de'] : ['de'];
    for (final country in countries) {
      try {
        final res = await http
            .get(Uri.parse('https://api.zippopotam.us/$country/$cleaned'))
            .timeout(const Duration(seconds: 6));
        if (res.statusCode != 200) continue;
        final data = json.decode(res.body);
        final places = data['places'] as List?;
        if (places == null || places.isEmpty) continue;
        final p = places.first;
        final lat = double.tryParse(p['latitude']?.toString() ?? '');
        final lng = double.tryParse(p['longitude']?.toString() ?? '');
        if (lat != null && lng != null) {
          return (lat: lat, lng: lng, place: p['place name']?.toString() ?? '');
        }
      } catch (_) {}
    }
    return null;
  }
}
