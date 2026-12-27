import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/grenzi_theme.dart';
import '../widgets/grenzi_icons.dart';

class ZollTab extends StatelessWidget {
  final double exchangeRate;
  const ZollTab({super.key, required this.exchangeRate});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text(
          'Zoll & Info',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: GrenziTheme.ink,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.05,
          children: [
            _buildTile(
              context,
              icon: const GrenziBagIcon(size: 54),
              title: 'Freigrenzen-\nRechner',
              onTap: () => _openCalculatorSheet(context),
            ),
            _buildTile(
              context,
              icon: const GrenziFoodIcon(size: 54),
              title: 'Waren-Check\n(Fleisch, Alkohol...)',
              onTap: () => _openLimitsSheet(context),
            ),
            _buildTile(
              context,
              icon: const GrenziClockFlagIcon(size: 54),
              title: 'Zollämter &\nÖffnungszeiten',
              onTap: () => _openCustomsOfficesSheet(context),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required Widget icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: GrenziTheme.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: GrenziTheme.cardShadow,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: GrenziTheme.ink,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCalculatorSheet(BuildContext context) {
    final controller = TextEditingController(text: '150');
    double inputEUR = 150;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: GrenziTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final mwstDE = inputEUR - (inputEUR / 1.19);
          final totalCHF = inputEUR * exchangeRate;
          final isZollfrei = totalCHF <= 300;
          final chMwSt = isZollfrei ? 0.0 : (totalCHF * 0.081);

          return Padding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Freigrenzen-Rechner',
                  style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: GrenziTheme.ink),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  style: GoogleFonts.plusJakartaSans(color: GrenziTheme.ink, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    labelText: 'Einkaufswert in EUR (€)',
                    filled: true,
                    fillColor: GrenziTheme.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    prefixIcon: const Icon(Icons.euro, color: GrenziTheme.orange),
                  ),
                  onChanged: (val) => setModalState(() => inputEUR = double.tryParse(val) ?? 0),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('DE MwSt Rückerstattung (19%):', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 13)),
                    Text('€ ${mwstDE.toStringAsFixed(2)}', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: GrenziTheme.green)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Wert in CHF (Live-Kurs):', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 13)),
                    Text('CHF ${totalCHF.toStringAsFixed(2)}', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: GrenziTheme.ink)),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isZollfrei ? GrenziTheme.green.withOpacity(0.12) : Colors.redAccent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(isZollfrei ? Icons.check_circle : Icons.warning, color: isZollfrei ? GrenziTheme.green : Colors.redAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isZollfrei ? 'ZOLLFREI IN DIE SCHWEIZ' : 'ZOLLPFLICHTIG (Über 300 CHF)',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w800,
                                color: isZollfrei ? GrenziTheme.green : Colors.redAccent,
                                fontSize: 13,
                              ),
                            ),
                            if (!isZollfrei)
                              Text('Schweizer MwSt (8.1%): ca. CHF ${chMwSt.toStringAsFixed(2)}', style: const TextStyle(color: GrenziTheme.secondaryText, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openLimitsSheet(BuildContext context) {
    final limits = [
      {'icon': Icons.restaurant, 'title': 'Fleisch & Fleischwaren', 'limit': '1 kg'},
      {'icon': Icons.local_drink, 'title': 'Alkohol (bis 18 Vol.-%)', 'limit': '5 Liter'},
      {'icon': Icons.wine_bar, 'title': 'Alkohol (über 18 Vol.-%)', 'limit': '1 Liter'},
      {'icon': Icons.smoking_rooms, 'title': 'Tabakwaren', 'limit': '250 Zigaretten'},
      {'icon': Icons.opacity, 'title': 'Butter & Speiseöle', 'limit': '1 kg / 1 Liter'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: GrenziTheme.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Waren-Check (Freigrenzen)', style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: GrenziTheme.ink)),
            const SizedBox(height: 14),
            ...limits.map((item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(item['icon'] as IconData, color: GrenziTheme.orange),
                  title: Text(item['title'] as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: GrenziTheme.background, borderRadius: BorderRadius.circular(8)),
                    child: Text(item['limit'] as String, style: GoogleFonts.plusJakartaSans(color: GrenziTheme.green, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  void _openCustomsOfficesSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: GrenziTheme.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Zollämter Hochrhein', style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: GrenziTheme.ink)),
            const SizedBox(height: 14),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.flag_rounded, color: GrenziTheme.orange),
              title: Text('Zollamt Laufenburg (Brücke)', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Reiseverkehr: 24/7 geöffnet'),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.flag_rounded, color: GrenziTheme.orange),
              title: Text('Zollamt Bad Säckingen / Stein', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Reiseverkehr: 24/7 geöffnet'),
            ),
          ],
        ),
      ),
    );
  }
}
