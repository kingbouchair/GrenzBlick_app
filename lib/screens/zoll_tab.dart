import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/holiday_service.dart';
import '../theme/grenzi_theme.dart';
import '../widgets/grenzi_icons.dart';
import '../widgets/tab_header.dart';

class ZollTab extends StatelessWidget {
  final double exchangeRate;
  const ZollTab({super.key, required this.exchangeRate});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        const TabHeader(
          title: 'Zoll & Info',
          subtitle: 'Einkaufs-Check, Freimengen, Zollämter & Feiertage',
          asset: 'assets/grenzi_zoll.png',
          assetHeight: 66,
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
              title: 'Einkaufs-Check',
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
            _buildTile(
              context,
              icon: const Icon(Icons.event_available_rounded,
                  size: 54, color: GrenziTheme.orange),
              title: 'Feiertage &\nSilvester-Zeiten',
              onTap: () => _openHolidaySheet(context),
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
    final controller = TextEditingController(text: '100');
    double inputEUR = 100;
    bool isFood = false;
    int persons = 1;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: GrenziTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final deRate = isFood ? 0.07 : 0.19;
          final chRate = isFood ? 0.026 : 0.081;
          final netEUR = inputEUR / (1 + deRate);
          final refundEUR = inputEUR - netEUR;
          final netCHF = netEUR * exchangeRate;
          final limitCHF = 150.0 * persons;
          final overLimit = netCHF > limitCHF;
          final swissVat = overLimit ? netCHF * chRate : 0.0;
          final endCHF = netCHF + swissVat;
          final savingCHF = inputEUR * exchangeRate - endCHF;
          final canRefund = inputEUR >= 50;

          return Padding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Einkaufs-Check',
                    style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: GrenziTheme.ink),
                  ),
                  const SizedBox(height: 4),
                  const Text('Lohnt sich der Einkauf in Deutschland?', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 12.5)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Allgemein 19 %'),
                          selected: !isFood,
                          selectedColor: GrenziTheme.orange.withOpacity(0.18),
                          onSelected: (_) => setModalState(() => isFood = false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Lebensmittel 7 %'),
                          selected: isFood,
                          selectedColor: GrenziTheme.orange.withOpacity(0.18),
                          onSelected: (_) => setModalState(() => isFood = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: GoogleFonts.plusJakartaSans(color: GrenziTheme.ink, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      labelText: 'Einkaufswert in EUR (inkl. dt. MwSt)',
                      filled: true,
                      fillColor: GrenziTheme.background,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      prefixIcon: const Icon(Icons.euro, color: GrenziTheme.orange),
                    ),
                    onChanged: (val) => setModalState(() => inputEUR = double.tryParse(val.replaceAll(',', '.')) ?? 0),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Personen (Freigrenze pro Person)', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 13)),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: persons > 1 ? () => setModalState(() => persons--) : null,
                        icon: const Icon(Icons.remove_circle_outline, color: GrenziTheme.orange),
                      ),
                      Text('$persons', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: GrenziTheme.ink)),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: persons < 5 ? () => setModalState(() => persons++) : null,
                        icon: const Icon(Icons.add_circle_outline, color: GrenziTheme.orange),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: GrenziTheme.background, borderRadius: BorderRadius.circular(14)),
                    child: Column(
                      children: [
                        _buildResultRow('Deutsche MwSt zurück (wenn Händler erstattet)', '€ ${refundEUR.toStringAsFixed(2)}'),
                        const SizedBox(height: 6),
                        _buildResultRow('Warenwert ohne dt. MwSt', 'CHF ${netCHF.toStringAsFixed(2)}'),
                        const SizedBox(height: 6),
                        _buildResultRow('Freigrenze ($persons × CHF 150)', 'CHF ${limitCHF.toStringAsFixed(0)}'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: overLimit ? Colors.redAccent.withOpacity(0.12) : GrenziTheme.green.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(overLimit ? Icons.warning : Icons.check_circle, color: overLimit ? Colors.redAccent : GrenziTheme.green),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                overLimit
                                    ? 'ÜBER DER FREIGRENZE – Schweizer MwSt ${isFood ? '2,6' : '8,1'} % auf den ganzen Wert'
                                    : 'UNTER DER FREIGRENZE – keine Schweizer MwSt',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w800,
                                  color: overLimit ? Colors.redAccent : GrenziTheme.green,
                                  fontSize: 12.5,
                                  height: 1.25,
                                ),
                              ),
                              if (overLimit)
                                Text('Am Zoll ca. CHF ${swissVat.toStringAsFixed(2)}', style: const TextStyle(color: GrenziTheme.secondaryText, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Endpreis in der Schweiz ca.', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 12)),
                            Text('CHF ${endCHF.toStringAsFixed(2)}', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: GrenziTheme.ink, fontSize: 18)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Ersparnis', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 12)),
                          Text(
                            '${savingCHF >= 0 ? '− ' : '+ '}CHF ${savingCHF.abs().toStringAsFixed(2)}',
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: savingCHF >= 0 ? GrenziTheme.green : Colors.redAccent, fontSize: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (!canRefund)
                    const Text('Hinweis: Ausfuhrschein erst ab 50 € pro Beleg möglich.', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 11.5, height: 1.3)),
                  if (!canRefund) const SizedBox(height: 4),
                  const Text(
                    'Regeln: Wertfreigrenze CHF 150 pro Person und Tag (seit 1.1.2025). Darüber zählt der ganze Wert. Der Wert ohne deutsche MwSt ist massgebend. Ein Einzelstück über CHF 150 ist immer steuerpflichtig. Fleisch, Alkohol und Tabak haben eigene Freimengen (siehe Waren-Check). Die Erstattung hängt vom Händler ab. Angaben ohne Gewähr.',
                    style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 11, height: 1.3),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildResultRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: GrenziTheme.secondaryText, fontSize: 12.5)),
        ),
        const SizedBox(width: 8),
        Text(value, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: GrenziTheme.ink, fontSize: 13)),
      ],
    );
  }

  void _openLimitsSheet(BuildContext context) {
    final limits = [
      {'icon': Icons.restaurant, 'title': 'Fleisch & Fleischwaren', 'limit': '1 kg'},
      {'icon': Icons.breakfast_dining, 'title': 'Butter & Rahm', 'limit': '1 kg / Liter'},
      {'icon': Icons.opacity, 'title': 'Speiseöle, Fette, Margarine', 'limit': '5 kg / Liter'},
      {'icon': Icons.local_drink, 'title': 'Alkohol (bis 18 Vol.-%)', 'limit': '5 Liter'},
      {'icon': Icons.wine_bar, 'title': 'Alkohol (über 18 Vol.-%)', 'limit': '1 Liter'},
      {'icon': Icons.smoking_rooms, 'title': 'Tabakwaren', 'limit': '250 Stück / 250 g'},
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
            const SizedBox(height: 8),
            const Text(
              'Freimengen pro Person und Tag. Alkohol und Tabak erst ab 17 Jahren. Quelle: BAZG.',
              style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 11, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }

  void _openCustomsOfficesSheet(BuildContext context) {
    const offices = [
      {
        'name': 'Zollamt Rheinfelden-Autobahn',
        'address': 'Warmbacher Straße 90, 79618 Rheinfelden',
        'stamp': 'Täglich 07:00 – 23:00',
        'office': 'Mo – Fr 04:45 – 22:00',
      },
      {
        'name': 'Zollamt Bad Säckingen',
        'address': 'Fricktalstraße 2, 79713 Bad Säckingen',
        'stamp': 'Mo – Fr 05:00 – 22:00\nSa 06:00 – 22:00\nSo & Feiertag 10:00 – 18:00',
        'office': 'Mo – Fr 07:00 – 17:00',
      },
      {
        'name': 'Zollamt Laufenburg',
        'address': 'Flößerstraße 2, 79725 Laufenburg',
        'stamp': 'Mo – Fr 07:30 – 22:00\nSa 08:30 – 22:00',
        'office': 'Mo – Fr 07:30 – 17:00',
      },
      {
        'name': 'Zollamt Waldshut',
        'address': 'Ausfuhrkassenzettel-Servicepoint\nRheinbrückenstraße 12, 79761 Waldshut-Tiengen',
        'stamp': 'Täglich rund um die Uhr (24/7)',
        'office': 'Mo – Fr 05:00 – 19:00\nSa 08:00 – 12:00',
      },
      {
        'name': 'Zollamt Rheinheim',
        'address': 'Ausfuhrschalter Rathausring 9\n(Bürgerzentrum), 79790 Küssaberg-Rheinheim',
        'stamp': 'Mo – Sa 08:30 – 21:00',
        'office': 'Mo – Sa 08:30 – 21:00',
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: GrenziTheme.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Zollämter Hochrhein', style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: GrenziTheme.ink)),
              const SizedBox(height: 4),
              const Text('Abstempeln = Reisendenabfertigung', style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 12)),
              const SizedBox(height: 14),
              ...offices.map((office) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: GrenziTheme.background,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.flag_rounded, color: GrenziTheme.orange, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                office['name']!,
                                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: GrenziTheme.ink, fontSize: 14.5),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Padding(
                          padding: const EdgeInsets.only(left: 28),
                          child: Text(office['address']!, style: const TextStyle(color: GrenziTheme.secondaryText, fontSize: 12, height: 1.25)),
                        ),
                        const SizedBox(height: 10),
                        _buildHoursRow('Abstempeln', office['stamp']!),
                        const SizedBox(height: 6),
                        _buildHoursRow('Büro', office['office']!),
                      ],
                    ),
                  )),
              const Text(
                'Quelle: zoll.de (Stand Dezember 2026). Feiertage können abweichen. Angaben ohne Gewähr.',
                style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 11, height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openHolidaySheet(BuildContext context) {
    final holidays = HolidayService.upcoming(DateTime.now(), count: 8);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: GrenziTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Feiertage & Öffnungszeiten',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 20, fontWeight: FontWeight.w800, color: GrenziTheme.ink),
              ),
              const SizedBox(height: 4),
              const Text(
                'Nächste Feiertage in Aargau (CH) und Baden-Württemberg (DE).',
                style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      GrenziTheme.orange.withOpacity(0.16),
                      GrenziTheme.orange.withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.celebration_rounded,
                            size: 20, color: GrenziTheme.orange),
                        const SizedBox(width: 8),
                        Text(
                          'Silvester & Neujahr',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 14.5, fontWeight: FontWeight.w800, color: GrenziTheme.ink),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Am 24.12. und 31.12. schliessen viele Läden früher: in der Schweiz oft um 16–18 Uhr, in Deutschland oft um 14–16 Uhr. Am 25./26.12. und am 1.1. sind die meisten Geschäfte geschlossen. Am 2.1. haben Schweizer Läden regional unterschiedlich offen.',
                      style: TextStyle(fontSize: 12.5, color: GrenziTheme.ink, height: 1.35),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Filialzeiten können abweichen – prüfe die Öffnungszeiten deines Ladens oder den Prospekt.',
                      style: TextStyle(fontSize: 11.5, color: GrenziTheme.secondaryText, height: 1.3),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ...holidays.map(_buildHolidayRow),
              const SizedBox(height: 4),
              const Text(
                'Feiertage ohne Gewähr. Regionale und lokale Regelungen können abweichen.',
                style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 11, height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHolidayRow(HolidayInfo holiday) {
    final d = holiday.date;
    final sameName = holiday.chName != null && holiday.chName == holiday.deName;
    final title = sameName
        ? holiday.chName!
        : (holiday.chName ?? holiday.deName ?? 'Feiertag');
    final alt = !sameName && holiday.chName != null && holiday.deName != null
        ? 'DE: ${holiday.deName}'
        : null;
    final dateLabel =
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year % 100}';

    Widget badge(String label, Color color) => Container(
          margin: const EdgeInsets.only(left: 4),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.11),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
                fontSize: 10, fontWeight: FontWeight.w800, color: color),
          ),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: GrenziTheme.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  HolidayService.weekdayShort(d),
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5, fontWeight: FontWeight.w800, color: GrenziTheme.orange),
                ),
                Text(
                  dateLabel,
                  style: const TextStyle(
                      fontSize: 10.5, color: GrenziTheme.secondaryText, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5, fontWeight: FontWeight.w700, color: GrenziTheme.ink, height: 1.2),
                ),
                if (alt != null)
                  Text(
                    alt,
                    style: const TextStyle(
                        fontSize: 11, color: GrenziTheme.secondaryText, height: 1.25),
                  ),
              ],
            ),
          ),
          if (holiday.chName != null) badge('CH', GrenziTheme.red),
          if (holiday.deName != null) badge('DE', GrenziTheme.ink),
        ],
      ),
    );
  }

  Widget _buildHoursRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: GrenziTheme.ink),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: GrenziTheme.green, height: 1.3),
          ),
        ),
      ],
    );
  }
}
