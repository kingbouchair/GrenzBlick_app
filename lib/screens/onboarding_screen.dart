import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/grenzi_theme.dart';
import '../widgets/grenzi_header.dart';
import '../widgets/grenzi_animated_mascot.dart';
import '../services/location_service.dart';
import '../services/plz_service.dart';
import 'main_navigation_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _plzController = TextEditingController(text: '5080');
  String _currency = 'CHF';
  double _radius = 15;
  double? _lat;
  double? _lng;
  bool _locating = false;
  String? _locationNote;

  Future<void> _detectLocation() async {
    setState(() {
      _locating = true;
      _locationNote = null;
    });
    final pos = await LocationService.getCurrentPosition();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (pos != null) {
        _lat = pos.lat;
        _lng = pos.lng;
      } else {
        _locationNote = 'Standort nicht verfügbar – nutze einfach die PLZ.';
      }
    });
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('plz', _plzController.text);
    await prefs.setString('currency', _currency);
    await prefs.setDouble('radius', _radius);
    var lat = _lat;
    var lng = _lng;
    if (lat == null || lng == null) {
      // Ohne GPS: PLZ in Koordinaten umwandeln, damit Suche und Entfernungen passen.
      final pos = await PlzService.resolve(_plzController.text);
      if (pos != null) {
        lat = pos.lat;
        lng = pos.lng;
      }
    }
    if (lat != null && lng != null) {
      await prefs.setDouble('lat', lat);
      await prefs.setDouble('lng', lng);
    } else {
      await prefs.remove('lat');
      await prefs.remove('lng');
    }
    await prefs.setBool('isOnboarded', true);

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
      );
    }
  }

  @override
  void dispose() {
    _plzController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GrenziTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            const GrenziHeader(logoSize: 34),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Friendly Grenzi Welcome Bubble
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: GrenziTheme.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: GrenziTheme.cardShadow,
                      ),
                      child: Row(
                        children: [
                          const GrenziAnimatedMascot(
                            baseAsset: 'assets/grenzi_welcome.png',
                            altFrameAsset: 'assets/grenzi_welcome_blink.png',
                            height: 96,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hallo! Ich bin Grenzi.',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: GrenziTheme.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Stell kurz deine Region & Währung ein – dann zeige ich dir sofort die besten Preise!',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    color: GrenziTheme.secondaryText,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // PLZ Input
                    Text(
                      'Deine Postleitzahl',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: GrenziTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: GrenziTheme.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: GrenziTheme.cardShadow,
                      ),
                      child: TextField(
                        controller: _plzController,
                        onChanged: (_) {
                          if (_lat != null || _locationNote != null) {
                            setState(() {
                              _lat = null;
                              _lng = null;
                              _locationNote = null;
                            });
                          }
                        },
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.plusJakartaSans(
                          color: GrenziTheme.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                        decoration: InputDecoration(
                          hintText: 'z.B. 5080',
                          hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                          prefixIcon: const Icon(Icons.location_on_rounded, color: GrenziTheme.orange),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(color: GrenziTheme.orange, width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _locating ? null : _detectLocation,
                        icon: _locating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: GrenziTheme.orange),
                              )
                            : const Icon(Icons.my_location_rounded, size: 18),
                        label: Text(
                          _locating ? 'Standort wird gesucht …' : 'Standort automatisch ermitteln',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: GrenziTheme.orange,
                          backgroundColor: GrenziTheme.white,
                          side: const BorderSide(color: GrenziTheme.orange, width: 1.4),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    if (_lat != null && _lng != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 16, color: GrenziTheme.green),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Standort übernommen (${_lat!.toStringAsFixed(3)}, ${_lng!.toStringAsFixed(3)}). PLZ ändern wechselt zurück auf manuell.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: GrenziTheme.green,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_locationNote != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _locationNote!,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Currency Pill Chips
                    Text(
                      'Heimwährung',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: GrenziTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildCurrencyPill('CHF (Schweiz)', 'CHF'),
                        const SizedBox(width: 12),
                        _buildCurrencyPill('EUR (Deutschland)', 'EUR'),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Radius Slider
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Suchradius',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: GrenziTheme.ink,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: GrenziTheme.orange.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_radius.round()} km',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: GrenziTheme.orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: GrenziTheme.orange,
                        inactiveTrackColor: GrenziTheme.borderLight,
                        thumbColor: GrenziTheme.orange,
                        overlayColor: GrenziTheme.orange.withOpacity(0.15),
                      ),
                      child: Slider(
                        value: _radius,
                        min: 5,
                        max: 30,
                        divisions: 5,
                        onChanged: (val) => setState(() => _radius = val),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // CTA Button
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: GrenziTheme.orange,
                          foregroundColor: GrenziTheme.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                        onPressed: _completeOnboarding,
                        child: Text(
                          'Los geht’s',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencyPill(String label, String value) {
    final selected = _currency == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _currency = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? GrenziTheme.orange : GrenziTheme.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: GrenziTheme.cardShadow,
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: selected ? GrenziTheme.white : GrenziTheme.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
