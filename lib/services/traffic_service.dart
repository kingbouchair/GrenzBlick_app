import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

/// Grenzübergang / Rheinbrücke am Hochrhein.
class BorderBridge {
  final String id;
  final String name;
  final String subtitle;
  final double lat;
  final double lng;
  final List<String> keywords;

  const BorderBridge({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.lat,
    required this.lng,
    required this.keywords,
  });
}

/// Eine Verkehrsmeldung aus den amtlichen DATEX-II-Daten der Landesmeldestelle BW.
class TrafficIncident {
  final String category; // Stau, Unfall, Baustelle, Sperrung, Meldung
  final String description;
  final String? location;
  final double? lat;
  final double? lng;
  final DateTime? updatedAt;
  final DateTime? validFrom;
  final DateTime? validUntil;

  const TrafficIncident({
    required this.category,
    required this.description,
    this.location,
    this.lat,
    this.lng,
    this.updatedAt,
    this.validFrom,
    this.validUntil,
  });

  double? distanceKmTo(BorderBridge bridge) {
    if (lat == null || lng == null) return null;
    const earthRadius = 6371.0;
    final dLat = (lat! - bridge.lat) * math.pi / 180;
    final dLng = (lng! - bridge.lng) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(bridge.lat * math.pi / 180) *
            math.cos(lat! * math.pi / 180) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  /// Gehört die Meldung zum Umkreis dieses Grenzübergangs?
  bool isNearBridge(BorderBridge bridge, {double maxKm = 8}) {
    final dist = distanceKmTo(bridge);
    if (dist != null) return dist <= maxKm;
    final text = '$description ${location ?? ''}'.toLowerCase();
    return bridge.keywords.any(text.contains);
  }

  bool matchesFilter(String filter) {
    switch (filter) {
      case 'Stau & Unfall':
        return category == 'Stau' || category == 'Unfall';
      case 'Baustelle':
        return category == 'Baustelle';
      case 'Sperrung':
        return category == 'Sperrung';
      default:
        return true;
    }
  }

  int get _priority {
    switch (category) {
      case 'Sperrung':
        return 0;
      case 'Unfall':
        return 1;
      case 'Stau':
        return 2;
      case 'Baustelle':
        return 3;
      default:
        return 4;
    }
  }
}

class TrafficService {
  /// Offene DATEX-II-Schnittstelle der Landesmeldestelle Baden-Württemberg
  /// über MobiData BW (Datenlizenz Deutschland – Namensnennung 2.0).
  static const String sourceUrl =
      'https://api.mobidata-bw.de/datasets/traffic/incidents/incidents_lmsbw.datex2.xml';
  static const String infoUrl = 'https://mobidata-bw.de/dataset/meldung';

  // Umkreis Hochrhein: Rheinfelden, Bad Säckingen, Laufenburg, Albbruck,
  // Waldshut, Kadelburg und Umgebung.
  static const double _minLat = 47.42;
  static const double _maxLat = 47.75;
  static const double _minLon = 7.50;
  static const double _maxLon = 8.50;

  /// Rheinbrücken / Grenzübergänge am Hochrhein (West → Ost).
  static const List<BorderBridge> bridges = [
    BorderBridge(
      id: 'rheinfelden_autobahn',
      name: 'Rheinfelden A861/A3',
      subtitle: 'Autobahnbrücke Rheinfelden (DE) ↔ Rheinfelden AG',
      lat: 47.5484,
      lng: 7.7583,
      keywords: ['rheinfelden'],
    ),
    BorderBridge(
      id: 'rheinfelden_alt',
      name: 'Rheinfelden Altstadt',
      subtitle: 'Alte Rheinbrücke (nur ÖPNV, Taxi, Landwirtschaft)',
      lat: 47.5552,
      lng: 7.7896,
      keywords: ['rheinfelden'],
    ),
    BorderBridge(
      id: 'saeckingen',
      name: 'Bad Säckingen – Stein',
      subtitle: 'Fridolinsbrücke B518 ↔ Stein AG',
      lat: 47.5462,
      lng: 7.9493,
      keywords: ['säckingen', 'saeckingen', 'stein'],
    ),
    BorderBridge(
      id: 'laufenburg',
      name: 'Laufenburg',
      subtitle: 'Hochrheinbrücke L151A ↔ Laufenburg AG',
      lat: 47.5617,
      lng: 8.0746,
      keywords: ['laufenburg'],
    ),
    BorderBridge(
      id: 'waldshut',
      name: 'Waldshut – Koblenz',
      subtitle: 'Rheinbrücke B34 ↔ Koblenz AG',
      lat: 47.6086,
      lng: 8.2328,
      keywords: ['waldshut', 'koblenz', 'tiengen'],
    ),
    BorderBridge(
      id: 'kadelburg',
      name: 'Kadelburg – Rheinheim',
      subtitle: 'Rheinbrücke nach Bad Zurzach',
      lat: 47.5861,
      lng: 8.3025,
      keywords: ['kadelburg', 'rheinheim', 'zurzach'],
    ),
    BorderBridge(
      id: 'kaiserstuhl',
      name: 'Hohentengen – Kaiserstuhl',
      subtitle: 'Rheinbrücke L161 ↔ Kaiserstuhl AG',
      lat: 47.5699,
      lng: 8.4191,
      keywords: ['hohentengen', 'kaiserstuhl'],
    ),
  ];

  static Future<List<TrafficIncident>> fetchHochrheinIncidents() async {
    final res = await http.get(Uri.parse(sourceUrl));
    if (res.statusCode != 200) {
      throw Exception('Verkehrsdaten nicht erreichbar (HTTP ${res.statusCode})');
    }
    final body = utf8.decode(res.bodyBytes);
    final doc = XmlDocument.parse(body);
    final incidents = <TrafficIncident>[];

    for (final situation in doc.descendants
        .whereType<XmlElement>()
        .where((e) => e.name.local == 'situation')) {
      for (final record in situation.childElements
          .where((e) => e.name.local == 'situationRecord')) {
        final rawType = _attribute(record, 'type') ?? '';
        final description = _comment(record, 'description');
        if (description == null || description.isEmpty) continue;
        final location = _comment(record, 'locationDescriptor');

        double? lat;
        double? lng;
        for (final display in record.descendants
            .whereType<XmlElement>()
            .where((e) => e.name.local == 'locationForDisplay')) {
          lat = double.tryParse(_childText(display, 'latitude') ?? '');
          lng = double.tryParse(_childText(display, 'longitude') ?? '');
          if (lat != null && lng != null) break;
        }

        final updatedAt = DateTime.tryParse(
          _childText(record, 'situationRecordVersionTime') ??
              _childText(record, 'situationRecordCreationTime') ??
              '',
        );

        DateTime? validFrom;
        DateTime? validUntil;
        for (final validity in record.childElements
            .where((e) => e.name.local == 'validity')) {
          for (final spec in validity.descendants
              .whereType<XmlElement>()
              .where((e) => e.name.local == 'validityTimeSpecification')) {
            validFrom = DateTime.tryParse(
                _childText(spec, 'overallStartTime') ?? '');
            validUntil =
                DateTime.tryParse(_childText(spec, 'overallEndTime') ?? '');
            if (validFrom == null || validUntil == null) {
              for (final period in spec.descendants
                  .whereType<XmlElement>()
                  .where((e) => e.name.local == 'validPeriod')) {
                validFrom ??=
                    DateTime.tryParse(_childText(period, 'startOfPeriod') ?? '');
                validUntil ??=
                    DateTime.tryParse(_childText(period, 'endOfPeriod') ?? '');
              }
            }
            if (validFrom != null || validUntil != null) break;
          }
          if (validFrom != null || validUntil != null) break;
        }

        // Ohne Koordinaten über Begriffe in der Meldung zuordnen.
        final inRegion = (lat != null && lng != null)
            ? (lat >= _minLat && lat <= _maxLat && lng >= _minLon && lng <= _maxLon)
            : _mentionsRegion(description);

        if (!inRegion) continue;

        incidents.add(TrafficIncident(
          category: _mapCategory(rawType, description),
          description: description.replaceAll(RegExp(r'\s+'), ' ').trim(),
          location: location?.replaceAll(RegExp(r'\s+'), ' ').trim(),
          lat: lat,
          lng: lng,
          updatedAt: updatedAt?.toLocal(),
          validFrom: validFrom?.toLocal(),
          validUntil: validUntil?.toLocal(),
        ));
      }
    }

    incidents.sort((a, b) {
      final p = a._priority.compareTo(b._priority);
      if (p != 0) return p;
      final at = a.updatedAt ?? DateTime(2000);
      final bt = b.updatedAt ?? DateTime(2000);
      return bt.compareTo(at);
    });
    return incidents;
  }

  static bool _mentionsRegion(String text) {
    final t = text.toLowerCase();
    const keys = [
      'laufenburg',
      'waldshut',
      'säckingen',
      'saeckingen',
      'rheinfelden',
      'albbruck',
      'kadelburg',
      'görwihl',
      'hochrhein',
      'grenzbrücke',
      'grenze',
    ];
    return keys.any(t.contains);
  }

  static String _mapCategory(String rawType, String description) {
    final lower = description.toLowerCase();
    switch (rawType) {
      case 'AbnormalTraffic':
        return 'Stau';
      case 'Accident':
        return 'Unfall';
      case 'MaintenanceWorks':
      case 'ConstructionWorks':
        return 'Baustelle';
      case 'RoadOrCarriagewayOrLaneManagement':
      case 'GeneralNetworkManagement':
      case 'ReroutingManagement':
      case 'Roadworks':
        return lower.contains('gesperrt') || lower.contains('sperrung')
            ? 'Sperrung'
            : 'Meldung';
      default:
        if (lower.contains('gesperrt') || lower.contains('vollsperrung')) {
          return 'Sperrung';
        }
        if (lower.contains('stau') || lower.contains('stockender verkehr')) {
          return 'Stau';
        }
        if (lower.contains('baustelle')) return 'Baustelle';
        if (lower.contains('unfall')) return 'Unfall';
        return 'Meldung';
    }
  }

  static String? _attribute(XmlElement element, String localName) {
    for (final attr in element.attributes) {
      if (attr.name.local == localName) return attr.value;
    }
    return null;
  }

  static String? _childText(XmlElement parent, String localName) {
    for (final child in parent.childElements) {
      if (child.name.local == localName) return child.innerText.trim();
    }
    return null;
  }

  static String? _comment(XmlElement record, String commentType) {
    for (final comment in record.childElements
        .where((e) => e.name.local == 'generalPublicComment')) {
      if (_childText(comment, 'commentType') != commentType) continue;
      for (final value in comment.descendants
          .whereType<XmlElement>()
          .where((e) => e.name.local == 'value')) {
        final text = value.innerText.trim();
        if (text.isNotEmpty) return text;
      }
    }
    return null;
  }
}
