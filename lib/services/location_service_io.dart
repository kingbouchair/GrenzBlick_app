/// Standort-Erkennung für Android/Desktop.
/// Aktuell nicht verfügbar: die App nutzt auf diesen Plattformen die PLZ.
class LocationService {
  static Future<({double lat, double lng})?> getCurrentPosition() async {
    return null;
  }
}
