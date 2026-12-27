import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/grenzi_theme.dart';
import '../widgets/grenzi_header.dart';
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

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('plz', _plzController.text);
    await prefs.setString('currency', _currency);
    await prefs.setDouble('radius', _radius);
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
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              'assets/images/grenzi_avatar.jpg',
                              width: 68,
                              height: 68,
                              fit: BoxFit.cover,
                            ),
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
