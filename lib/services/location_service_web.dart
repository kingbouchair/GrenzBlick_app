import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// Ermittelt den aktuellen Standort über die Browser-Geolocation.
/// Gibt null zurück, wenn der Nutzer ablehnt oder keine Position verfügbar ist.
class LocationService {
  static Future<({double lat, double lng})?> getCurrentPosition() async {
    final completer = Completer<({double lat, double lng})?>();
    try {
      web.window.navigator.geolocation.getCurrentPosition(
        ((web.GeolocationPosition pos) {
          if (!completer.isCompleted) {
            completer.complete((
              lat: pos.coords.latitude,
              lng: pos.coords.longitude,
            ));
          }
        }).toJS,
        ((web.GeolocationPositionError err) {
          if (!completer.isCompleted) completer.complete(null);
        }).toJS,
        web.PositionOptions(
          enableHighAccuracy: true,
          timeout: 10000,
          maximumAge: 60000,
        ),
      );
    } catch (_) {
      if (!completer.isCompleted) completer.complete(null);
    }
    return completer.future;
  }
}
