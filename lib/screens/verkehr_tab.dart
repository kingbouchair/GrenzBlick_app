import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/grenzi_theme.dart';
import '../services/traffic_service.dart';
import '../widgets/tab_header.dart';

class VerkehrTab extends StatefulWidget {
  /// Wird von der Navigation erhöht, sobald der Tab geöffnet wird.
  final int refreshToken;

  const VerkehrTab({super.key, this.refreshToken = 0});

  @override
  State<VerkehrTab> createState() => _VerkehrTabState();
}

class _VerkehrTabState extends State<VerkehrTab> with WidgetsBindingObserver {
  static const List<String> _filters = [
    'Alle',
    'Stau & Unfall',
    'Baustelle',
    'Sperrung',
  ];

  static const String _bridgePrefKey = 'verkehr_bridge';

  List<TrafficIncident>? _incidents;
  String? _error;
  String _filter = 'Alle';
  BorderBridge? _selectedBridge;
  DateTime? _lastUpdated;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadBridgePref();
    _load();
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (mounted) _load(silent: true);
    });
  }

  @override
  void didUpdateWidget(covariant VerkehrTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken != oldWidget.refreshToken) {
      _load(silent: true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Beim Zurückkehren in die App (Tab wieder sichtbar / App im Vordergrund)
    // Verkehrsmeldungen sofort neu laden.
    if (state == AppLifecycleState.resumed) {
      _load(silent: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadBridgePref() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_bridgePrefKey);
      if (id == null || !mounted) return;
      for (final bridge in TrafficService.bridges) {
        if (bridge.id == id) {
          setState(() => _selectedBridge = bridge);
          break;
        }
      }
    } catch (_) {}
  }

  Future<void> _selectBridge(BorderBridge? bridge) async {
    setState(() => _selectedBridge = bridge);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (bridge == null) {
        await prefs.remove(_bridgePrefKey);
      } else {
        await prefs.setString(_bridgePrefKey, bridge.id);
      }
    } catch (_) {}
  }

  Future<void> _openRouteToBridge(BorderBridge bridge) async {
    final url =
        'https://www.google.com/maps/dir/?api=1&destination=${bridge.lat},${bridge.lng}';
    await _openUrl(url);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _incidents = null;
        _error = null;
      });
    }
    try {
      final data = await TrafficService.fetchHochrheinIncidents();
      if (!mounted) return;
      setState(() {
        _incidents = data;
        _lastUpdated = DateTime.now();
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (silent && _incidents != null) return; // alte Daten behalten
      setState(() {
        _incidents = <TrafficIncident>[];
        _error = 'Verkehrsmeldungen konnten nicht geladen werden.';
      });
    }
  }

  Future<void> _openUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  Future<void> _openIncidentOnMap(TrafficIncident incident) async {
    final String query;
    if (incident.lat != null && incident.lng != null) {
      query = '${incident.lat},${incident.lng}';
    } else {
      query = incident.location ?? incident.description;
    }
    final url =
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}';
    await _openUrl(url);
  }

  @override
  Widget build(BuildContext context) {
    final all = _incidents;
    final bridge = _selectedBridge;
    final filtered = all
        ?.where((i) =>
            i.matchesFilter(_filter) && (bridge == null || i.isNearBridge(bridge)))
        .toList();

    return RefreshIndicator(
      color: GrenziTheme.orange,
      onRefresh: () => _load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          TabHeader(
            title: 'Stau',
            subtitle: 'Live-Verkehrsmeldungen Hochrhein & Grenzbrücken',
            asset: 'assets/grenzi_verkehr.png',
            assetHeight: 62,
            action: IconButton(
              tooltip: 'Aktualisieren',
              onPressed: () => _load(),
              icon: const Icon(Icons.refresh_rounded, color: GrenziTheme.orange),
            ),
          ),
          const SizedBox(height: 14),

          // Mein Grenzübergang
          Text(
            'Mein Grenzübergang',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: GrenziTheme.ink,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildBridgeChip(null, 'Ganzer Hochrhein', null),
                ...TrafficService.bridges.map((b) {
                  final count = all?.where((i) => i.isNearBridge(b)).length;
                  return _buildBridgeChip(b, b.name, count);
                }),
              ],
            ),
          ),
          if (bridge != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: GrenziTheme.orange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on_rounded, size: 16, color: GrenziTheme.orange),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bridge.subtitle,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: GrenziTheme.ink,
                          ),
                        ),
                        Text(
                          'Meldungen im Umkreis von 8 km',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: GrenziTheme.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _openRouteToBridge(bridge),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.near_me_rounded, size: 14, color: GrenziTheme.orange),
                          const SizedBox(width: 3),
                          Text(
                            'Route',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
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
            ),
          ],
          const SizedBox(height: 14),

          // Filter-Pills
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _filters.map(_buildFilterPill).toList(),
          ),
          const SizedBox(height: 16),

          if (all == null)
            _buildLoading()
          else if (_error != null)
            _buildMessage(
              icon: Icons.cloud_off_rounded,
              title: _error!,
              subtitle: 'Bitte später nochmal versuchen oder nach unten ziehen.',
              actionLabel: 'Erneut laden',
              onAction: _load,
            )
          else if (filtered!.isEmpty)
            _buildMessage(
              icon: Icons.check_circle_outline_rounded,
              title: bridge != null
                  ? (_filter == 'Alle'
                      ? 'Keine Meldungen an ${bridge.name}'
                      : 'Keine Meldungen (${bridge.name}, „$_filter“)')
                  : (_filter == 'Alle'
                      ? 'Keine Meldungen für den Hochrhein'
                      : 'Keine Meldungen für „$_filter“'),
              subtitle:
                  'In den amtlichen Daten ist aktuell nichts gemeldet. Keine Meldung heißt aber nicht automatisch freie Fahrt.',
            )
          else
            ...filtered.map(_buildIncidentCard),

          const SizedBox(height: 8),
          _buildAttribution(),
        ],
      ),
    );
  }

  Widget _buildBridgeChip(BorderBridge? bridge, String label, int? count) {
    final active = bridge == null
        ? _selectedBridge == null
        : _selectedBridge?.id == bridge.id;
    final text = count != null && count > 0 ? '$label ($count)' : label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _selectBridge(bridge),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: active ? GrenziTheme.ink : GrenziTheme.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: GrenziTheme.cardShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                bridge == null ? Icons.map_outlined : Icons.location_on_outlined,
                size: 14,
                color: active ? GrenziTheme.white : GrenziTheme.orange,
              ),
              const SizedBox(width: 4),
              Text(
                text,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? GrenziTheme.white : GrenziTheme.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _formatValidity(TrafficIncident incident) {
    final now = DateTime.now();
    final from = incident.validFrom;
    final until = incident.validUntil;
    if (from == null && until == null) return null;
    if (until != null && until.isBefore(now)) return null;

    String date(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    String time(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

    if (from != null && from.isAfter(now)) {
      if (until != null) {
        return 'Geplant: ${date(from)} ${time(from)} – ${date(until)} ${time(until)}';
      }
      return 'Geplant ab ${date(from)} ${time(from)}';
    }
    if (until != null) {
      return 'Gültig bis ${date(until)}, ${time(until)} Uhr';
    }
    return null;
  }

  Widget _buildFilterPill(String label) {
    final active = _filter == label;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() => _filter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? GrenziTheme.orange : GrenziTheme.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: GrenziTheme.cardShadow,
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: active ? GrenziTheme.white : GrenziTheme.secondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          children: [
            Image.asset('assets/grenzi_idle.png', height: 110, fit: BoxFit.contain),
            const SizedBox(height: 14),
            const CircularProgressIndicator(color: GrenziTheme.orange),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: GrenziTheme.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: GrenziTheme.cardShadow,
      ),
      child: Column(
        children: [
          Image.asset('assets/grenzi_idle.png', height: 110, fit: BoxFit.contain),
          const SizedBox(height: 10),
          Icon(icon, color: GrenziTheme.orange, size: 26),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: GrenziTheme.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: GrenziTheme.secondaryText,
              height: 1.3,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: GrenziTheme.orange,
                side: const BorderSide(color: GrenziTheme.orange),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                actionLabel,
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'Sperrung':
        return const Color(0xFFDC2626);
      case 'Unfall':
        return const Color(0xFFDC2626);
      case 'Stau':
        return const Color(0xFFEA580C);
      case 'Baustelle':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF2563EB);
    }
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Sperrung':
        return Icons.block_rounded;
      case 'Unfall':
        return Icons.car_crash_rounded;
      case 'Stau':
        return Icons.traffic_rounded;
      case 'Baustelle':
        return Icons.construction_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m Uhr';
  }

  Widget _buildIncidentCard(TrafficIncident incident) {
    final color = _categoryColor(incident.category);
    final time = _formatTime(incident.updatedAt);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _openIncidentOnMap(incident),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: GrenziTheme.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: GrenziTheme.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(_categoryIcon(incident.category), color: color, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          incident.category,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (time.isNotEmpty)
                        Text(
                          time,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: GrenziTheme.secondaryText,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    incident.description,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: GrenziTheme.ink,
                      height: 1.3,
                    ),
                  ),
                  if (incident.location != null && incident.location!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      incident.location!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: GrenziTheme.secondaryText,
                      ),
                    ),
                  ],
                  if (_formatValidity(incident) != null) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.schedule_rounded,
                            size: 13, color: GrenziTheme.secondaryText),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _formatValidity(incident)!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: GrenziTheme.secondaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (_selectedBridge != null && incident.distanceKmTo(_selectedBridge!) != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      'ca. ${incident.distanceKmTo(_selectedBridge!)!.toStringAsFixed(1).replaceAll('.', ',')} km von ${_selectedBridge!.name}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: GrenziTheme.orange,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.near_me_rounded, size: 14, color: GrenziTheme.orange),
                      const SizedBox(width: 4),
                      Text(
                        'Auf Karte ansehen',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: GrenziTheme.orange,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttribution() {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _openUrl(TrafficService.infoUrl),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Text(
          'Quelle: Landesmeldestelle BW über MobiData BW (dl-de/by-2-0)'
          '${_lastUpdated != null ? ' · Stand ${_formatTime(_lastUpdated)}' : ''}. '
          'Amtliche Meldungen, Stand ca. alle 10 Min. Keine Meldung heißt nicht automatisch freie Fahrt.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: GrenziTheme.secondaryText,
            height: 1.3,
          ),
        ),
      ),
    );
  }
}
