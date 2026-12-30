import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/link_service.dart';
import '../services/offer_service.dart';
import '../theme/grenzi_theme.dart';
import '../widgets/tab_header.dart';

/// Eigener Tab für alle Wochen-Prospekte (Schweiz und Deutschland).
class ProspekteTab extends StatefulWidget {
  const ProspekteTab({super.key});

  @override
  State<ProspekteTab> createState() => _ProspekteTabState();
}

class _ProspekteTabState extends State<ProspekteTab> {
  String _filter = 'Alle';

  @override
  Widget build(BuildContext context) {
    final chStores = OfferService.stores.where((s) => s.country == 'CH').toList();
    final deStores = OfferService.stores.where((s) => s.country == 'DE').toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        const TabHeader(
          title: 'Prospekte',
          subtitle: 'Wochenprospekte & Aktionen · immer aktuell',
          asset: 'assets/grenzi_angebote.png',
          assetHeight: 64,
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                GrenziTheme.orange.withOpacity(0.14),
                GrenziTheme.orange.withOpacity(0.04),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: GrenziTheme.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    size: 18, color: GrenziTheme.orange),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Immer der aktuelle Prospekt',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: GrenziTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    const Text(
                      'Die Links öffnen automatisch die neueste Ausgabe. Kein App-Update nötig.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: GrenziTheme.secondaryText,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: ['Alle', 'CH', 'DE'].map((f) {
            final selected = _filter == f;
            final label = f == 'Alle' ? 'Alle' : (f == 'CH' ? 'Schweiz' : 'Deutschland');
            return ChoiceChip(
              label: Text(label),
              selected: selected,
              showCheckmark: false,
              backgroundColor: GrenziTheme.white,
              selectedColor: GrenziTheme.orange,
              side: BorderSide(
                color: selected ? GrenziTheme.orange : GrenziTheme.borderLight,
              ),
              labelStyle: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? GrenziTheme.white : GrenziTheme.secondaryText,
              ),
              onSelected: (_) => setState(() => _filter = f),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        if (_filter != 'DE') ...[
          _countryHeader('🇨🇭 Schweiz', chStores.length),
          const SizedBox(height: 8),
          ...chStores.map(_buildStoreTile),
          const SizedBox(height: 10),
        ],
        if (_filter != 'CH') ...[
          _countryHeader('🇩🇪 Deutschland', deStores.length),
          const SizedBox(height: 8),
          ...deStores.map(_buildStoreTile),
          const SizedBox(height: 10),
        ],
        const Text(
          'Tippe auf einen Händler, um den aktuellen Prospekt zu öffnen. Die Links führen zu prospektlupe.ch (CH), prospektevergleich.de (DE) und bei ALDI SÜD direkt zum Wochenprospekt. Preise ohne Gewähr, Aktionen wechseln wöchentlich.',
          style: TextStyle(
              color: GrenziTheme.secondaryText, fontSize: 11, height: 1.3),
        ),
      ],
    );
  }

  Widget _countryHeader(String title, int count) {
    return Row(
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: GrenziTheme.ink,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$count Händler',
          style: const TextStyle(
            fontSize: 12,
            color: GrenziTheme.secondaryText,
          ),
        ),
      ],
    );
  }

  Widget _buildStoreTile(ProspectusStore store) {
    final isCh = store.country == 'CH';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: GrenziTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: GrenziTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => LinkService.openWithFeedback(context, store.url),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: GrenziTheme.background,
                    shape: BoxShape.circle,
                  ),
                  child: Text(isCh ? '🇨🇭' : '🇩🇪',
                      style: const TextStyle(fontSize: 17)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: GrenziTheme.ink,
                        ),
                      ),
                      Text(
                        store.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: GrenziTheme.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: GrenziTheme.orange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Öffnen',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: GrenziTheme.orange,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.open_in_new_rounded,
                          size: 14, color: GrenziTheme.orange),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
