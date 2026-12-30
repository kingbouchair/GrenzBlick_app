import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Ein Wochen-/Top-Deal mit Link zur Quelle.
class WeeklyDeal {
  final String store;
  final String country; // 'CH' oder 'DE'
  final String title;
  final String detail;
  final double price;
  final String currency; // 'CHF' oder 'EUR'
  final double? oldPrice;
  final int? discountPercent;
  final String validity;
  final String url;
  final DateTime? validUntil;

  const WeeklyDeal({
    required this.store,
    required this.country,
    required this.title,
    required this.detail,
    required this.price,
    required this.currency,
    this.oldPrice,
    this.discountPercent,
    required this.validity,
    required this.url,
    this.validUntil,
  });

  factory WeeklyDeal.fromJson(Map<String, dynamic> json) => WeeklyDeal(
        store: json['store']?.toString() ?? 'Aktion',
        country: json['country']?.toString() ?? 'CH',
        title: json['title']?.toString() ?? '',
        detail: json['detail']?.toString() ?? '',
        price: _toDouble(json['price']) ?? 0,
        currency: json['currency']?.toString() ?? 'CHF',
        oldPrice: _toDouble(json['oldPrice']),
        discountPercent: _toInt(json['discountPercent']),
        validity: json['validity']?.toString() ?? '',
        url: json['url']?.toString() ?? '',
        validUntil: DateTime.tryParse(json['validUntil']?.toString() ?? ''),
      );

  Map<String, dynamic> toJson() => {
        'store': store,
        'country': country,
        'title': title,
        'detail': detail,
        'price': price,
        'currency': currency,
        if (oldPrice != null) 'oldPrice': oldPrice,
        if (discountPercent != null) 'discountPercent': discountPercent,
        'validity': validity,
        'url': url,
        if (validUntil != null) 'validUntil': validUntil!.toIso8601String(),
      };

  /// Aktionen mit bekanntem Enddatum verschwinden danach automatisch.
  bool isExpiredAt(DateTime now) =>
      validUntil != null && !now.isBefore(validUntil!);
}

/// Händler mit Link zum jeweils aktuellen Prospekt.
class ProspectusStore {
  final String name;
  final String country; // 'CH' oder 'DE'
  final String url;
  final String note;

  const ProspectusStore({
    required this.name,
    required this.country,
    required this.url,
    required this.note,
  });
}

/// Geladene Angebotsliste inkl. Stand und Ablaufdatum.
class OfferFeed {
  final List<WeeklyDeal> deals;
  final DateTime updatedAt;
  final bool live;
  final DateTime expiresAt;

  const OfferFeed({
    required this.deals,
    required this.updatedAt,
    required this.live,
    required this.expiresAt,
  });

  /// Ab diesem Zeitpunkt gilt der Stand als abgelaufen.
  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);
}

/// Lädt Top-Deals automatisch:
/// 1. Live von aktionis.ch (Schweiz) – wird beim Öffnen und per Pull-to-Refresh geholt.
///    Im Web läuft der Abruf über den eigenen Proxy der Webseite (kein CORS-Problem).
/// 2. Deutschland-Aktionen aus der gebündelten Datei (mit Enddatum, laufen automatisch aus).
/// 3. Fällt bei Offline auf den letzten Cache oder die eingebaute Datei zurück.
///    Cache und Datei haben ein Ablaufdatum; danach verschwinden alte CH-Deals.
class OfferService {
  static const String _cacheKey = 'offer_feed_v2';
  static const String _assetPath = 'assets/data/offers.json';
  static const String _aktionisUrl = 'https://www.aktionis.ch/deals';
  static const String _proxyEnv = String.fromEnvironment('DEALS_PROXY_URL');
  static const Duration _freshFor = Duration(hours: 2);
  static const Duration _liveTtl = Duration(hours: 24);

  static OfferFeed? _seedMemory;

  /// Sofort verfügbare Liste: letzter Cache oder eingebaute Datei.
  static Future<OfferFeed> loadCached() async {
    final now = DateTime.now();
    final cached = await _readCache();
    if (cached != null) return _clean(cached, now);
    return _clean(await _loadSeed(), now);
  }

  /// Holt frische Deals von aktionis.ch. Gibt null zurück, wenn nichts
  /// Neues geladen wurde (Cache noch frisch, offline oder Seite geändert).
  static Future<OfferFeed?> refresh({bool forceRefresh = false}) async {
    final now = DateTime.now();
    final cached = await _readCache();

    if (!forceRefresh &&
        cached != null &&
        cached.live &&
        !cached.isExpiredAt(now) &&
        now.difference(cached.updatedAt) < _freshFor) {
      return null;
    }

    try {
      final liveDeals = await _fetchAktionisDeals();
      if (liveDeals.isNotEmpty) {
        final base = cached ?? await _loadSeed();
        final deDeals = base.deals
            .where((d) => d.country == 'DE' && !d.isExpiredAt(now))
            .toList();
        final merged = <WeeklyDeal>[...liveDeals, ...deDeals]
          ..sort(_byDiscount);
        final feed = OfferFeed(
          deals: merged,
          updatedAt: now,
          live: true,
          expiresAt: now.add(_liveTtl),
        );
        await _writeCache(feed);
        return feed;
      }
    } catch (e) {
      debugPrint('Aktionis Live-Abruf fehlgeschlagen: $e');
    }
    return null;
  }

  /// Entfernt abgelaufene Aktionen. Ist der ganze Stand abgelaufen, werden
  /// auch die Schweizer Deals ausgeblendet (sie gelten nur mit Live-Abruf).
  static OfferFeed _clean(OfferFeed feed, DateTime now) {
    final expired = feed.isExpiredAt(now);
    final deals = feed.deals.where((d) {
      if (d.isExpiredAt(now)) return false;
      if (expired && d.country == 'CH') return false;
      return true;
    }).toList()
      ..sort(_byDiscount);
    return OfferFeed(
      deals: deals,
      updatedAt: feed.updatedAt,
      live: feed.live && !expired,
      expiresAt: feed.expiresAt,
    );
  }

  static int _byDiscount(WeeklyDeal a, WeeklyDeal b) {
    final d = (b.discountPercent ?? 0).compareTo(a.discountPercent ?? 0);
    if (d != 0) return d;
    return a.price.compareTo(b.price);
  }

  static Uri _dealsUri() {
    if (_proxyEnv.isNotEmpty) return Uri.parse(_proxyEnv);
    // Im Web liegt der Proxy auf derselben Domain wie die App.
    if (kIsWeb) return Uri.base.resolve('/api/deals');
    return Uri.parse(_aktionisUrl);
  }

  static Future<List<WeeklyDeal>> _fetchAktionisDeals() async {
    final uri = _dealsUri();
    final viaProxy = _proxyEnv.isNotEmpty || kIsWeb;
    final res = viaProxy
        ? await http.get(uri).timeout(const Duration(seconds: 12))
        : await http.get(
            uri,
            headers: const {
              'User-Agent': 'Mozilla/5.0 (Linux; Android 13) Grenzi/1.2',
              'Accept': 'text/html',
            },
          ).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }
    final html = utf8.decode(res.bodyBytes);
    return parseAktionisHtml(html);
  }

  /// Liest die aktuellen Deal-Karten aus der aktionis.ch-Übersichtsseite.
  /// Öffentlich, damit die Logik testbar ist.
  static List<WeeklyDeal> parseAktionisHtml(String html) {
    final cardRe = RegExp(
      r'<div data-upox-id="(\d+)" class="card dealtype-deal">([\s\S]*?)<div class="card-actions-wrapper">',
    );
    final deals = <WeeklyDeal>[];
    final seen = <String>{};

    for (final match in cardRe.allMatches(html)) {
      final card = match.group(2) ?? '';
      final store = _unescape(
        _first(card, r'class="card-merchant">[\s\S]*?alt="([^"]+)"') ?? '',
      ).trim();
      final title = _unescape(
        _first(card, r'<h3[^>]*class="card-title[^"]*"[^>]*>\s*([\s\S]*?)</h3>') ?? '',
      ).replaceAll(RegExp(r'\s+'), ' ').trim();
      final price = _parsePrice(
        _first(card, r'class="price-new"[^>]*>([^<]*)'),
      );
      final oldPrice = _parsePrice(
        _first(card, r'class="price-old"[^>]*>([^<]*)'),
      );
      final discount = _parseInt(
        _first(card, r'class="price-discount"[^>]*>([^<]*)'),
      );
      final href = _first(card, r'href="(/deals/[^"]+)"');

      if (store.isEmpty || title.isEmpty || href == null) continue;
      if (price == null || price <= 0) continue;
      // Alltagsaktionen zeigen – keine Möbel oder Grossgeräte.
      if (price > 100) continue;

      // Mehrere Farb-/Sortenvarianten mit gleichem Preis nur einmal zeigen.
      final key =
          '$store|${price.toStringAsFixed(2)}|${(oldPrice ?? 0).toStringAsFixed(2)}|$discount';
      if (!seen.add(key)) continue;

      final desc = _unescape(
        _first(card, r'<p[^>]*class="card-description[^"]*"[^>]*>\s*([\s\S]*?)</p>') ?? '',
      ).replaceAll(RegExp(r'\s+'), ' ').trim();

      deals.add(WeeklyDeal(
        store: store,
        country: 'CH',
        title: title,
        detail: desc.isEmpty ? 'Aktion bei $store' : _shorten(desc, 78),
        price: price,
        currency: 'CHF',
        oldPrice: oldPrice,
        discountPercent: discount,
        validity: 'Aktuell auf aktionis.ch',
        url: 'https://aktionis.ch$href',
      ));
    }

    deals.sort(_byDiscount);
    return deals.take(12).toList();
  }

  static Future<OfferFeed> _loadSeed() async {
    if (_seedMemory != null) return _seedMemory!;
    try {
      final raw = await rootBundle.loadString(_assetPath);
      final data = json.decode(raw) as Map<String, dynamic>;
      final list = (data['deals'] as List? ?? [])
          .whereType<Map>()
          .map((e) => WeeklyDeal.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final updated =
          DateTime.tryParse(data['updatedAt']?.toString() ?? '')?.toLocal() ??
              DateTime.now();
      final expires =
          DateTime.tryParse(data['validUntil']?.toString() ?? '')?.toLocal() ??
              updated.add(const Duration(hours: 48));
      _seedMemory = OfferFeed(
        deals: list,
        updatedAt: updated,
        live: false,
        expiresAt: expires,
      );
      return _seedMemory!;
    } catch (e) {
      debugPrint('Angebots-Datei konnte nicht gelesen werden: $e');
      final now = DateTime.now();
      return OfferFeed(
        deals: const [],
        updatedAt: now,
        live: false,
        expiresAt: now.add(const Duration(hours: 24)),
      );
    }
  }

  static Future<OfferFeed?> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) return null;
      final data = json.decode(raw) as Map<String, dynamic>;
      final list = (data['deals'] as List? ?? [])
          .whereType<Map>()
          .map((e) => WeeklyDeal.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final updated =
          DateTime.tryParse(data['updatedAt']?.toString() ?? '')?.toLocal();
      if (updated == null) return null;
      final expires =
          DateTime.tryParse(data['expiresAt']?.toString() ?? '')?.toLocal() ??
              updated.add(_liveTtl);
      return OfferFeed(
        deals: list,
        updatedAt: updated,
        live: data['live'] == true,
        expiresAt: expires,
      );
    } catch (e) {
      debugPrint('Angebots-Cache konnte nicht gelesen werden: $e');
      return null;
    }
  }

  static Future<void> _writeCache(OfferFeed feed) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        json.encode({
          'updatedAt': feed.updatedAt.toUtc().toIso8601String(),
          'expiresAt': feed.expiresAt.toUtc().toIso8601String(),
          'live': feed.live,
          'deals': feed.deals.map((d) => d.toJson()).toList(),
        }),
      );
    } catch (e) {
      debugPrint('Angebots-Cache konnte nicht gespeichert werden: $e');
    }
  }

  static String? _first(String text, String pattern) {
    final m = RegExp(pattern).firstMatch(text);
    return m?.group(1);
  }

  static double? _parsePrice(String? raw) {
    if (raw == null) return null;
    final m = RegExp(r'\d+(?:[.,]\d+)?').firstMatch(raw);
    if (m == null) return null;
    return _toDouble(m.group(0)!.replaceAll(',', '.'));
  }

  static int? _parseInt(String? raw) {
    if (raw == null) return null;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : int.tryParse(digits);
  }

  static String _shorten(String text, int max) {
    if (text.length <= max) return text;
    final cut = text.substring(0, max);
    final space = cut.lastIndexOf(' ');
    return '${space > 20 ? cut.substring(0, space) : cut}…';
  }

  static String _unescape(String text) => text
      .replaceAll('&#039;', "'")
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&#034;', '"')
      .replaceAll('&amp;', '&')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&ndash;', '–')
      .replaceAll('&#8211;', '–')
      .replaceAll('&euro;', '€');

  /// Alle Händler mit Link zum aktuellen Prospekt.
  ///
  /// Die Links zeigen auf zwei Prospekt-Sammelseiten (prospektlupe.ch für
  /// die Schweiz, prospektevergleich.de für Deutschland). Diese Seiten sind
  /// auch auf dem Handy erreichbar und zeigen immer die neueste Ausgabe.
  /// ALDI SÜD nutzt die Prospekt-Startseite, die automatisch zur aktuellen
  /// Woche weiterleitet (kein festes KW-Link mehr).
  static const List<ProspectusStore> stores = [
    // Schweiz
    ProspectusStore(name: 'Coop', country: 'CH', url: 'https://prospektlupe.ch/coop', note: 'Aktionen & Prospekt'),
    ProspectusStore(name: 'Migros', country: 'CH', url: 'https://prospektlupe.ch/migros', note: 'Aktionen & Prospekt'),
    ProspectusStore(name: 'Lidl', country: 'CH', url: 'https://prospektlupe.ch/lidl', note: 'Wochenprospekt'),
    ProspectusStore(name: 'ALDI SUISSE', country: 'CH', url: 'https://prospektlupe.ch/aldi-suisse', note: 'Wochenprospekt'),
    ProspectusStore(name: 'Denner', country: 'CH', url: 'https://prospektlupe.ch/denner', note: 'Aktionen & Prospekt'),
    ProspectusStore(name: "OTTO'S", country: 'CH', url: 'https://prospektlupe.ch/ottos', note: 'Prospekt'),
    ProspectusStore(name: 'Jumbo', country: 'CH', url: 'https://prospektlupe.ch/jumbo', note: 'Aktionen & Prospekt'),
    ProspectusStore(name: 'SPAR', country: 'CH', url: 'https://prospektlupe.ch/spar', note: 'Aktionen & Prospekt'),
    ProspectusStore(name: 'Volg', country: 'CH', url: 'https://prospektlupe.ch/volg', note: 'Aktionen'),
    ProspectusStore(name: 'Manor', country: 'CH', url: 'https://prospektlupe.ch/manor', note: 'Aktionen & Prospekt'),
    ProspectusStore(name: 'Landi', country: 'CH', url: 'https://prospektlupe.ch/landi', note: 'Aktionen & Prospekt'),
    ProspectusStore(name: 'TopCC', country: 'CH', url: 'https://prospektlupe.ch/topcc', note: 'Wochen-Hits'),
    ProspectusStore(name: 'Lipo', country: 'CH', url: 'https://prospektlupe.ch/lipo', note: 'Aktionen'),
    // Deutschland
    ProspectusStore(name: 'Lidl', country: 'DE', url: 'https://prospektevergleich.de/lidl', note: 'Wochenprospekt'),
    ProspectusStore(name: 'ALDI SÜD', country: 'DE', url: 'https://prospekt.aldi-sued.de/', note: 'Aktueller Wochenprospekt'),
    ProspectusStore(name: 'ALDI Nord', country: 'DE', url: 'https://prospektevergleich.de/aldi-nord', note: 'Wochenprospekt'),
    ProspectusStore(name: 'Penny', country: 'DE', url: 'https://prospektevergleich.de/penny', note: 'Prospekt'),
    ProspectusStore(name: 'Netto', country: 'DE', url: 'https://prospektevergleich.de/netto-marken-discount', note: 'Prospekt'),
    ProspectusStore(name: 'EDEKA', country: 'DE', url: 'https://prospektevergleich.de/edeka', note: 'Prospekt'),
    ProspectusStore(name: 'Norma', country: 'DE', url: 'https://prospektevergleich.de/norma', note: 'Prospekt'),
    ProspectusStore(name: 'Kaufland', country: 'DE', url: 'https://prospektevergleich.de/kaufland', note: 'Prospekt'),
  ];
}

double? _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.replaceAll(',', '.'));
  return null;
}

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}
