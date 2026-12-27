import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/grenzi_theme.dart';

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

class _TankenTabState extends State<TankenTab> {
  final String _apiKey = "780326d0-ceae-4fac-aca7-9cf3d194e2de";
  List<Map<String, dynamic>> _allStations = [];
  bool _isLoadingStations = true;
  bool _sortByPrice = false;

  Map<String, dynamic>? _cheapestE5Station;
  Map<String, dynamic>? _cheapestDieselStation;

  @override
  void initState() {
    super.initState();
    _fetchCombinedStations();
  }

  Future<void> _openMaps(String brand, String street, String place) async {
    final query = Uri.encodeComponent('$brand, $street, $place');
    final googleUrl = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    try {
      if (await canLaunchUrl(googleUrl)) {
        await launchUrl(googleUrl, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Karten konnte nicht geöffnet werden: $e');
    }
  }

  Future<void> _fetchCombinedStations() async {
    setState(() => _isLoadingStations = true);

    final prefs = await SharedPreferences.getInstance();
    final radius = prefs.getDouble('radius') ?? 15.0;

    final url = Uri.parse(
      'https://creativecommons.tankerkoenig.de/json/list.php?lat=47.563&lng=8.062&rad=$radius&sort=dist&type=all&apikey=$_apiKey',
    );

    List<Map<String, dynamic>> combined = [];

    // 1. Deutsche Tankstellen von Tankerkönig abrufen
    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['ok'] == true) {
          final List<dynamic> deList = data['stations'] ?? [];
          for (var st in deList) {
            final double? e5EUR = (st['e5'] is num) ? (st['e5'] as num).toDouble() : null;
            final double? dieselEUR = (st['diesel'] is num) ? (st['diesel'] as num).toDouble() : null;
            final double distance = (st['dist'] is num) ? (st['dist'] as num).toDouble() : 5.0;

            combined.add({
              'id': st['id'],
              'brand': st['brand'] ?? st['name'] ?? 'Tankstelle',
              'street': "${st['street'] ?? ''} ${st['houseNumber'] ?? ''}".trim(),
              'place': "${st['place'] ?? ''} (DE)",
              'country': 'DE',
              'isOpen': st['isOpen'] ?? false,
              'hasShop': st['isOpen'] ?? false,
              'dist': distance,
              'e5EUR': e5EUR,
              'dieselEUR': dieselEUR,
              'e5CHF': e5EUR != null ? e5EUR * widget.exchangeRate : null,
              'dieselCHF': dieselEUR != null ? dieselEUR * widget.exchangeRate : null,
            });
          }
        }
      }
    } catch (_) {}

    // 2. Schweizer Tankstellen aus Supabase abrufen
    try {
      final response = await Supabase.instance.client.from('swiss_stations').select();
      for (var chSt in response) {
        final double? e5CHF = (chSt['e5_chf'] is num) ? (chSt['e5_chf'] as num).toDouble() : null;
        final double? dieselCHF = (chSt['diesel_chf'] is num) ? (chSt['diesel_chf'] as num).toDouble() : null;

        double dist = 1.2;
        final id = chSt['id'].toString();
        if (id.contains('oil')) dist = 0.5;
        if (id.contains('kaisten')) dist = 3.5;
        if (id.contains('stein')) dist = 5.8;
        if (id.contains('rheinfelden')) dist = 14.2;

        combined.add({
          'id': chSt['id'],
          'brand': chSt['brand'] ?? 'Tankstelle',
          'street': chSt['street'] ?? '',
          'place': chSt['place'] ?? '',
          'country': 'CH',
          'isOpen': chSt['is_open'] ?? true,
          'hasShop': chSt['has_shop'] ?? true,
          'dist': dist,
          'e5CHF': e5CHF,
          'dieselCHF': dieselCHF,
          'e5EUR': e5CHF != null ? e5CHF / widget.exchangeRate : null,
          'dieselEUR': dieselCHF != null ? dieselCHF / widget.exchangeRate : null,
          'updatedAt': chSt['updated_at']?.toString(),
        });
      }
    } catch (e) {
      debugPrint('Supabase Info: $e');
    }

    _sortStations(combined);
    _calculateBestPrices(combined);

    if (mounted) {
      setState(() {
        _allStations = combined;
        _isLoadingStations = false;
      });
    }
  }

  void _sortStations(List<Map<String, dynamic>> stations) {
    if (_sortByPrice) {
      stations.sort((a, b) {
        final double aPrice = (widget.displayCurrency == 'CHF' ? a['e5CHF'] : a['e5EUR']) ?? 999.0;
        final double bPrice = (widget.displayCurrency == 'CHF' ? b['e5CHF'] : b['e5EUR']) ?? 999.0;
        return aPrice.compareTo(bPrice);
      });
    } else {
      stations.sort((a, b) => (a['dist'] as double).compareTo(b['dist'] as double));
    }
  }

  void _calculateBestPrices(List<Map<String, dynamic>> stations) {
    Map<String, dynamic>? bestE5;
    Map<String, dynamic>? bestDiesel;

    for (var st in stations) {
      final double? price = (widget.displayCurrency == 'CHF') ? st['e5CHF'] : st['e5EUR'];
      if (price != null && price > 0) {
        if (bestE5 == null) {
          bestE5 = st;
        } else {
          final double comparePrice = (widget.displayCurrency == 'CHF') ? bestE5['e5CHF'] : bestE5['e5EUR'];
          if (price < comparePrice) bestE5 = st;
        }
      }

      final double? dPrice = (widget.displayCurrency == 'CHF') ? st['dieselCHF'] : st['dieselEUR'];
      if (dPrice != null && dPrice > 0) {
        if (bestDiesel == null) {
          bestDiesel = st;
        } else {
          final double compareDPrice = (widget.displayCurrency == 'CHF') ? bestDiesel['dieselCHF'] : bestDiesel['dieselEUR'];
          if (dPrice < compareDPrice) bestDiesel = st;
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

  @override
  Widget build(BuildContext context) {
    _calculateBestPrices(_allStations);

    return RefreshIndicator(
      color: GrenziTheme.orange,
      onRefresh: () async {
        widget.onRefreshRate();
        await _fetchCombinedStations();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          // Header Row: Title + FX & Currency Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tanken',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: GrenziTheme.ink,
                ),
              ),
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
                  const SizedBox(width: 8),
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
                        widget.displayCurrency,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: GrenziTheme.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Bestpreis-Kacheln (2 nebeneinander)
          if (!_isLoadingStations && _allStations.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: _buildBestPriceCard(
                    badge: 'Bester E5 / 95',
                    station: _cheapestE5Station,
                    price: _cheapestE5Station == null
                        ? null
                        : (widget.displayCurrency == 'CHF' ? _cheapestE5Station!['e5CHF'] : _cheapestE5Station!['e5EUR']),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildBestPriceCard(
                    badge: 'Bester Diesel',
                    station: _cheapestDieselStation,
                    price: _cheapestDieselStation == null
                        ? null
                        : (widget.displayCurrency == 'CHF' ? _cheapestDieselStation!['dieselCHF'] : _cheapestDieselStation!['dieselEUR']),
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
                  _buildSortPill('Günstigster Preis', _sortByPrice, () {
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
            const Padding(
              padding: EdgeInsets.all(40.0),
              child: Center(child: CircularProgressIndicator(color: GrenziTheme.orange)),
            )
          else if (_allStations.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text('Keine Tankstellen gefunden.', style: TextStyle(color: GrenziTheme.secondaryText)),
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
      onTap: station == null ? null : () => _openMaps(station['brand'], station['street'], station['place']),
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: GrenziTheme.orange.withOpacity(0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge,
                style: GoogleFonts.plusJakartaSans(
                  color: GrenziTheme.orange,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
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

    final double? e5EUR = st['e5EUR'];
    final double? dieselEUR = st['dieselEUR'];
    final double? e5CHF = st['e5CHF'];
    final double? dieselCHF = st['dieselCHF'];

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
                    Text(
                      name,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: GrenziTheme.ink,
                      ),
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
                      _formatPrice(widget.displayCurrency == 'CHF' ? e5CHF : e5EUR),
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 17, color: GrenziTheme.ink),
                    ),
                    Text(
                      widget.displayCurrency == 'CHF'
                          ? (e5EUR != null ? '€ ${e5EUR.toStringAsFixed(3)}' : '')
                          : (e5CHF != null ? 'CHF ${e5CHF.toStringAsFixed(3)}' : ''),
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
                      _formatPrice(widget.displayCurrency == 'CHF' ? dieselCHF : dieselEUR),
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 17, color: GrenziTheme.ink),
                    ),
                    Text(
                      widget.displayCurrency == 'CHF'
                          ? (dieselEUR != null ? '€ ${dieselEUR.toStringAsFixed(3)}' : '')
                          : (dieselCHF != null ? 'CHF ${dieselCHF.toStringAsFixed(3)}' : ''),
                      style: const TextStyle(color: GrenziTheme.secondaryText, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Bottom: Route in Maps link
          InkWell(
            onTap: () => _openMaps(name, street, place),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.near_me_rounded, size: 15, color: GrenziTheme.orange),
                const SizedBox(width: 5),
                Text(
                  'Route in Maps',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: GrenziTheme.orange,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
