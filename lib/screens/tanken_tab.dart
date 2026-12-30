import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/link_service.dart';
import '../theme/grenzi_theme.dart';
import '../widgets/tab_header.dart';

class TankenTab extends StatefulWidget {
  final double exchangeRate;
  final VoidCallback onRefreshRate;
  final bool isLoadingRate;
  final String displayCurrency;
  final VoidCallback onToggleCurrency;

  const TankenTab({
    super.key,
    required this.exchangeRate,
    required this.onRefreshRate,
    required this.isLoadingRate,
    required this.displayCurrency,
    required this.onToggleCurrency,
  });

  @override
  State<TankenTab> createState() => _TankenTabState();
}

class _TankenTabState extends State<TankenTab> with WidgetsBindingObserver {
  final String _apiKey = "780326d0-ceae-4fac-aca7-9cf3d194e2de";
  List<Map<String, dynamic>> _allStations = [];
  bool _isLoadingStations = true;
  bool _sortByPrice = false;
  bool _deFailed = false;
  bool _chFailed = false;
  DateTime? _lastFetch;

  Timer? _autoRefreshTimer;
  bool _isFetching = false;
  static const String _cacheKey = 'stations_cache_v1';

  /// CH-Preise gelten als veraltet, wenn sie länger als das nicht aktualisiert wurden.
  static const Duration _staleAfter = Duration(hours: 2);

  /// Ungefähre Koordinaten der Schweizer Tankstellen (swisstopo/OSM).
  /// Wird für echte Entfernungen und die Karten-Route gebraucht.
  static const Map<String, List<double>> _chCoords = {
    'ch_oil_laufenburg': [47.55935, 8.05773],
    'ch_socar_laufenburg': [47.55992, 8.05966],
    'ch_agrola_kaisten': [47.53918, 8.04525],
    'ch_tamoil_kaisten': [47.55103, 8.05177],
    'ch_schraner_sulz': [47.54374, 8.09641],
    'ch_bp_sisseln': [47.55318, 7.99112],
    'ch_coop_laufenburg': [47.55877, 8.06211],
    'ch_avia_laufenburg': [47.55877, 8.06211],
  };

  Map<String, dynamic>? _cheapestE5Station;
  Map<String, dynamic>? _cheapestDieselStation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreCacheAndFetch();
    // Preise automatisch alle 15 Minuten aktualisieren, solange die App offen ist.
    _autoRefreshTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      if (mounted) {
        widget.onRefreshRate();
        _fetchCombinedStations(silent: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      widget.onRefreshRate();
      _fetchCombinedStations(silent: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  double _distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const earthRadius = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  Future<void> _openMaps(Map<String, dynamic> station) async {
    final String destination;
    if (station['country'] == 'CH') {
      final coords = _chCoords[station['id']?.toString()];
      destination = coords != null
          ? '${coords[0]},${coords[1]}'
          : Uri.encodeComponent("${station['brand']}, ${station['street']}, ${station['place']}");
    } else {
      destination = Uri.encodeComponent(
        "${station['brand']}, ${station['street']}, ${station['place']}".trim(),
      );
    }
    final url = 'https://www.google.com/maps/dir/?api=1&destination=$destination';
    await LinkService.openWithFeedback(context, url);
  }

  Future<void> _fetchCombinedStations({bool silent = false}) async {
    if (_isFetching) return;
    _isFetching = true;
    try {
      await _doFetchCombinedStations(silent: silent);
    } finally {
      _isFetching = false;
    }
  }

  Future<void> _doFetchCombinedStations({bool silent = false}) async {
    if (!silent) {
      setState(() => _isLoadingStations = true);
    }

    final prefs = await SharedPreferences.getInstance();
    final radius = prefs.getDouble('radius') ?? 15.0;
    final lat = prefs.getDouble('lat') ?? 47.563;
    final lng = prefs.getDouble('lng') ?? 8.062;

    final url = Uri.parse(
      'https://creativecommons.tankerkoenig.de/json/list.php?lat=$lat&lng=$lng&rad=$radius&sort=dist&type=all&apikey=$_apiKey',
    );

    // Letzten Stand merken: fällt eine Quelle aus, bleiben ihre Tankstellen
    // aus Cache bzw. Anzeige erhalten statt zu verschwinden.
    final previous = List<Map<String, dynamic>>.from(_allStations);
    final List<Map<String, dynamic>> freshDe = [];
    final List<Map<String, dynamic>> freshCh = [];
    var deFailed = false;
    var chFailed = false;

    // 1. Deutsche Tankstellen von Tankerkönig (Preise in EUR)
    try {
      final res = await http.get(url).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['ok'] == true) {
          final List<dynamic> deList = data['stations'] ?? [];
          for (var st in deList) {
            final double? e5EUR = (st['e5'] is num) ? (st['e5'] as num).toDouble() : null;
            final double? dieselEUR = (st['diesel'] is num) ? (st['diesel'] as num).toDouble() : null;
            final double distance = (st['dist'] is num) ? (st['dist'] as num).toDouble() : 999.0;

            freshDe.add({
              'id': st['id'],
              'brand': st['brand'] ?? st['name'] ?? 'Tankstelle',
              'street': "${st['street'] ?? ''} ${st['houseNumber'] ?? ''}".trim(),
              'place': "${st['place'] ?? ''} (DE)",
              'country': 'DE',
              'currency': 'EUR',
              'isOpen': st['isOpen'] ?? false,
              'dist': distance,
              'e5Local': e5EUR,
              'dieselLocal': dieselEUR,
            });
          }
        } else {
          deFailed = true;
        }
      } else {
        deFailed = true;
      }
    } catch (_) {
      deFailed = true;
    }

    // 2. Schweizer Tankstellen aus Supabase (Preise in CHF)
    try {
      final response = await Supabase.instance.client.from('swiss_stations').select();
      for (var chSt in response) {
        final double? e5CHF = (chSt['e5_chf'] is num) ? (chSt['e5_chf'] as num).toDouble() : null;
        final double? dieselCHF = (chSt['diesel_chf'] is num) ? (chSt['diesel_chf'] as num).toDouble() : null;

        final id = chSt['id'].toString();
        double dist = 999.0;
        final coords = _chCoords[id];
        if (coords != null) {
          dist = _distanceKm(lat, lng, coords[0], coords[1]);
        }

        final updatedAt = DateTime.tryParse(chSt['updated_at']?.toString() ?? '')?.toLocal();
        final isStale = updatedAt == null || DateTime.now().difference(updatedAt) > _staleAfter;

        freshCh.add({
          'id': chSt['id'],
          'brand': chSt['brand'] ?? 'Tankstelle',
          'street': chSt['street'] ?? '',
          'place': chSt['place'] ?? '',
          'country': 'CH',
          'currency': 'CHF',
          'isOpen': chSt['is_open'] ?? true,
          'dist': dist,
          'e5Local': e5CHF,
          'dieselLocal': dieselCHF,
          'updatedAt': updatedAt,
          'isStale': isStale,
        });
      }
    } catch (e) {
      debugPrint('Supabase Info: $e');
      chFailed = true;
    }

    // Ausgefallene Quelle: gespeicherte Tankstellen weiter anzeigen.
    final List<Map<String, dynamic>> combined = [];
    if (deFailed) {
      combined.addAll(previous.where((st) => st['country'] == 'DE'));
    } else {
      combined.addAll(freshDe);
    }
    if (chFailed) {
      for (final st in previous.where((s) => s['country'] == 'CH')) {
        final copy = Map<String, dynamic>.from(st);
        final coords = _chCoords[copy['id']?.toString()];
        if (coords != null) {
          copy['dist'] = _distanceKm(lat, lng, coords[0], coords[1]);
        }
        combined.add(copy);
      }
    } else {
      combined.addAll(freshCh);
    }

    _sortStations(combined);
    _calculateBestPrices(combined);

    final fetchedAt = DateTime.now();
    if (mounted) {
      setState(() {
        _allStations = combined;
        _isLoadingStations = false;
        _deFailed = deFailed;
        _chFailed = chFailed;
        _lastFetch = fetchedAt;
      });
    }
    if (!deFailed || !chFailed) {
      await _saveCache(combined, fetchedAt);
    }
  }

  /// Zeigt zuletzt geladene Preise sofort an und holt danach frische Daten.
  Future<void> _restoreCacheAndFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null) {
        final data = json.decode(raw) as Map<String, dynamic>;
        final list = (data['stations'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        for (final st in list) {
          final rawDate = st['updatedAt'];
          st['updatedAt'] = rawDate is String
              ? DateTime.tryParse(rawDate)?.toLocal()
              : null;
        }
        if (list.isNotEmpty && mounted) {
          setState(() {
            _allStations = list;
            _isLoadingStations = false;
            _lastFetch = DateTime.tryParse(
                    data['fetchedAt']?.toString() ?? '')
                ?.toLocal();
          });
        }
      }
    } catch (e) {
      debugPrint('Tanken-Cache konnte nicht gelesen werden: $e');
    }
    if (mounted) {
      await _fetchCombinedStations(silent: _allStations.isNotEmpty);
    }
  }

  Future<void> _saveCache(
      List<Map<String, dynamic>> stations, DateTime fetchedAt) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final serial = stations.map((st) {
        return <String, dynamic>{
          ...st,
          'updatedAt': st['updatedAt'] is DateTime
              ? (st['updatedAt'] as DateTime).toIso8601String()
              : null,
          'isStale': false,
        };
      }).toList();
      await prefs.setString(
        _cacheKey,
        json.encode({
          'fetchedAt': fetchedAt.toIso8601String(),
          'stations': serial,
        }),
      );
    } catch (e) {
      debugPrint('Tanken-Cache konnte nicht gespeichert werden: $e');
    }
  }

  /// Rechnet einen Preis in die gewünschte Währung um (Live-Kurs).
  double? _convert(double? value, String fromCurrency, String toCurrency) {
    if (value == null || value <= 0) return null;
    if (fromCurrency == toCurrency) return value;
    const chf = 'CHF';
    const eur = 'EUR';
    if (fromCurrency == eur && toCurrency == chf) return value * widget.exchangeRate;
    if (fromCurrency == chf && toCurrency == eur) return value / widget.exchangeRate;
    return value;
  }

  double? _e5In(Map<String, dynamic> st, String currency) =>
      _convert(st['e5Local'] as double?, st['currency'] as String, currency);

  double? _dieselIn(Map<String, dynamic> st, String currency) =>
      _convert(st['dieselLocal'] as double?, st['currency'] as String, currency);

  bool _isStale(Map<String, dynamic> st) {
    if (st['country'] != 'CH') return false;
    final updatedAt = st['updatedAt'] as DateTime?;
    if (updatedAt == null) return true;
    return DateTime.now().difference(updatedAt) > _staleAfter;
  }

  bool _isClosed(Map<String, dynamic> st) => st['isOpen'] == false;

  void _sortStations(List<Map<String, dynamic>> stations) {
    if (_sortByPrice) {
      final currency = widget.displayCurrency;
      stations.sort((a, b) {
        // Geschlossene Tankstellen und veraltete CH-Preise nach unten.
        final aBad = (_isClosed(a) || _isStale(a) || _e5In(a, currency) == null) ? 1 : 0;
        final bBad = (_isClosed(b) || _isStale(b) || _e5In(b, currency) == null) ? 1 : 0;
        if (aBad != bBad) return aBad.compareTo(bBad);
        final aPrice = _e5In(a, currency) ?? 999.0;
        final bPrice = _e5In(b, currency) ?? 999.0;
        return aPrice.compareTo(bPrice);
      });
    } else {
      stations.sort((a, b) {
        final aBad = (_isClosed(a) || _isStale(a)) ? 1 : 0;
        final bBad = (_isClosed(b) || _isStale(b)) ? 1 : 0;
        if (aBad != bBad) return aBad.compareTo(bBad);
        return (a['dist'] as double).compareTo(b['dist'] as double);
      });
    }
  }

  void _calculateBestPrices(List<Map<String, dynamic>> stations) {
    Map<String, dynamic>? bestE5;
    Map<String, dynamic>? bestDiesel;
    final currency = widget.displayCurrency;

    for (var st in stations) {
      if (_isClosed(st) || _isStale(st)) continue;

      final double? price = _e5In(st, currency);
      if (price != null) {
        if (bestE5 == null || price < (_e5In(bestE5, currency) ?? 999.0)) {
          bestE5 = st;
        }
      }

      final double? dPrice = _dieselIn(st, currency);
      if (dPrice != null) {
        if (bestDiesel == null || dPrice < (_dieselIn(bestDiesel, currency) ?? 999.0)) {
          bestDiesel = st;
        }
      }
    }

    _cheapestE5Station = bestE5;
    _cheapestDieselStation = bestDiesel;
  }

  String _formatPrice(double? val) {
    if (val == null) return 'N/A';
    final prefix = widget.displayCurrency == 'CHF' ? 'CHF ' : '€ ';
    return '$prefix${val.toStringAsFixed(3)}';
  }

  String _formatLocalPrice(Map<String, dynamic> st, double? localValue) {
    if (localValue == null) return '';
    final cur = st['currency'] == 'EUR' ? '€' : 'CHF';
    return '$cur ${localValue.toStringAsFixed(3)}';
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  String _formatTime(DateTime dt) => '${_two(dt.hour)}:${_two(dt.minute)}';

  @override
  Widget build(BuildContext context) {
    _calculateBestPrices(_allStations);
    final currency = widget.displayCurrency;

    return RefreshIndicator(
      color: GrenziTheme.orange,
      onRefresh: () async {
        widget.onRefreshRate();
        await _fetchCombinedStations(silent: true);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          const TabHeader(
            title: 'Tanken',
            subtitle: 'Live-Preise DE & CH · aktualisiert automatisch',
            asset: 'assets/grenzi_tanken.png',
            assetHeight: 54,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: GrenziTheme.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: GrenziTheme.cardShadow,
                ),
                child: Text(
                  '1 € = ${widget.exchangeRate.toStringAsFixed(4)} CHF',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: GrenziTheme.secondaryText,
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.onToggleCurrency,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: GrenziTheme.orange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Anzeige in ${widget.displayCurrency}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: GrenziTheme.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_lastFetch != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.schedule_rounded, size: 13, color: GrenziTheme.secondaryText),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Preise geladen um ${_formatTime(_lastFetch!)} · Auto-Aktualisierung alle 15 Min.',
                    style: const TextStyle(fontSize: 11, color: GrenziTheme.secondaryText),
                  ),
                ),
              ],
            ),
          ],
          if (_deFailed || _chFailed) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.wifi_off_rounded, size: 16, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      [
                        if (_deFailed) 'Deutsche Preise (Tankerkönig) konnten nicht geladen werden.',
                        if (_chFailed) 'Schweizer Preise konnten nicht geladen werden.',
                      ].join(' '),
                      style: const TextStyle(fontSize: 11.5, color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!_isLoadingStations && _allStations.any((st) => _isStale(st))) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFFB45309)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_allStations.where((st) => _isStale(st)).length} Schweizer Tankstellen haben ältere Preise – für sie liefert die Quelle gerade keine aktuellen Daten.',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF92400E), height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Bestpreis-Kacheln (2 nebeneinander), ganz oben im Tanken-Tab
          if (!_isLoadingStations && _allStations.isNotEmpty) ...[
            Text(
              'Günstigste Preise',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: GrenziTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildBestPriceCard(
                    badge: 'Günstigster Benzin (E5)',
                    station: _cheapestE5Station,
                    price: _cheapestE5Station == null
                        ? null
                        : _e5In(_cheapestE5Station!, currency),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildBestPriceCard(
                    badge: 'Günstigster Diesel',
                    station: _cheapestDieselStation,
                    price: _cheapestDieselStation == null
                        ? null
                        : _dieselIn(_cheapestDieselStation!, currency),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Segmented Pill Switch: Entfernung | Günstigster Preis
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: GrenziTheme.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: GrenziTheme.cardShadow,
              ),
              child: Row(
                children: [
                  _buildSortPill('Entfernung', !_sortByPrice, () {
                    setState(() {
                      _sortByPrice = false;
                      _sortStations(_allStations);
                    });
                  }),
                  _buildSortPill('Günstigstes E5', _sortByPrice, () {
                    setState(() {
                      _sortByPrice = true;
                      _sortStations(_allStations);
                    });
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (_isLoadingStations)
            Padding(
              padding: const EdgeInsets.all(40.0),
              child: Center(
                child: Column(
                  children: [
                    Image.asset('assets/grenzi_idle.png', height: 110, fit: BoxFit.contain),
                    const SizedBox(height: 14),
                    const CircularProgressIndicator(color: GrenziTheme.orange),
                  ],
                ),
              ),
            )
          else if (_allStations.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Center(
                child: Column(
                  children: [
                    Image.asset('assets/grenzi_idle.png', height: 120, fit: BoxFit.contain),
                    const SizedBox(height: 12),
                    const Text('Keine Tankstellen gefunden.', style: TextStyle(color: GrenziTheme.secondaryText)),
                  ],
                ),
              ),
            )
          else
            ..._allStations.map(_buildStationCard),
        ],
      ),
    );
  }

  Widget _buildBestPriceCard({
    required String badge,
    required Map<String, dynamic>? station,
    required double? price,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: station == null ? null : () => _openMaps(station),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: GrenziTheme.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: GrenziTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: GrenziTheme.orange.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        badge,
                        style: GoogleFonts.plusJakartaSans(
                          color: GrenziTheme.orange,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.near_me_rounded,
                  size: 17,
                  color: station == null ? GrenziTheme.borderLight : GrenziTheme.orange,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _formatPrice(price),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: GrenziTheme.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              station != null ? '${station['country'] == 'DE' ? '🇩🇪' : '🇨🇭'} ${station['brand']}' : 'N/A',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: GrenziTheme.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortPill(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? GrenziTheme.orange : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: active ? GrenziTheme.white : GrenziTheme.secondaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStationCard(Map<String, dynamic> st) {
    final String name = st['brand'];
    final String street = st['street'];
    final String place = st['place'];
    final String country = st['country'];
    final double dist = st['dist'] ?? 0.0;
    final currency = widget.displayCurrency;

    final double? e5 = _e5In(st, currency);
    final double? diesel = _dieselIn(st, currency);
    final double? e5Local = st['e5Local'];
    final double? dieselLocal = st['dieselLocal'];
    final bool closed = _isClosed(st);
    final bool stale = _isStale(st);
    final DateTime? updatedAt = st['updatedAt'] as DateTime?;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GrenziTheme.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: GrenziTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Flag + Brand + Address + Distance
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: GrenziTheme.background,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(country == 'DE' ? '🇩🇪' : '🇨🇭', style: const TextStyle(fontSize: 16)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: GrenziTheme.ink,
                            ),
                          ),
                        ),
                        if (closed) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Geschlossen',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.redAccent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '$street, $place',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: GrenziTheme.secondaryText, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                '${dist.toStringAsFixed(1)} km',
                style: GoogleFonts.plusJakartaSans(
                  color: GrenziTheme.secondaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (country == 'CH' && updatedAt != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  stale ? Icons.warning_amber_rounded : Icons.schedule_rounded,
                  size: 12,
                  color: stale ? Colors.redAccent : GrenziTheme.secondaryText,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    stale
                        ? 'CH-Preis evtl. veraltet · Stand ${_two(updatedAt.day)}.${_two(updatedAt.month)}., ${_formatTime(updatedAt)}'
                        : 'CH-Preis aktualisiert um ${_formatTime(updatedAt)}',
                    style: TextStyle(
                      color: stale ? Colors.redAccent : GrenziTheme.secondaryText,
                      fontSize: 10.5,
                      fontWeight: stale ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),

          // Middle: 2 clean price columns
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Super E5 / 95', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 11, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      _formatPrice(e5),
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 17, color: GrenziTheme.ink),
                    ),
                    Text(
                      currency == 'CHF'
                          ? _formatLocalPrice(st, st['currency'] == 'EUR' ? e5Local : null)
                          : _formatLocalPrice(st, st['currency'] == 'CHF' ? e5Local : null),
                      style: const TextStyle(color: GrenziTheme.secondaryText, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Diesel', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 11, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      _formatPrice(diesel),
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 17, color: GrenziTheme.ink),
                    ),
                    Text(
                      currency == 'CHF'
                          ? _formatLocalPrice(st, st['currency'] == 'EUR' ? dieselLocal : null)
                          : _formatLocalPrice(st, st['currency'] == 'CHF' ? dieselLocal : null),
                      style: const TextStyle(color: GrenziTheme.secondaryText, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Bottom: Route in Maps button (ganze Breite, gut tippbar)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openMaps(st),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: GrenziTheme.orange.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.near_me_rounded, size: 16, color: GrenziTheme.orange),
                  const SizedBox(width: 6),
                  Text(
                    'Route in Maps öffnen',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: GrenziTheme.orange,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
