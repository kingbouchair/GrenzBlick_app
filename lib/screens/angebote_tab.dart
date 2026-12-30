import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/link_service.dart';
import '../services/offer_service.dart';
import '../theme/grenzi_theme.dart';
import '../widgets/tab_header.dart';

class AngeboteTab extends StatefulWidget {
  final double exchangeRate;
  const AngeboteTab({super.key, this.exchangeRate = 0.93});

  @override
  State<AngeboteTab> createState() => _AngeboteTabState();
}

class _AngeboteTabState extends State<AngeboteTab> {
  String _filter = 'Alle';
  OfferFeed? _feed;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initFeed();
  }

  /// Erst sofort Cache/Datei zeigen, dann im Hintergrund live aktualisieren.
  Future<void> _initFeed() async {
    final initial = await OfferService.loadCached();
    if (!mounted) return;
    setState(() {
      _feed = initial;
      _loading = false;
    });
    await _refreshFeed();
  }

  Future<void> _refreshFeed({bool force = false}) async {
    final feed = await OfferService.refresh(forceRefresh: force);
    if (!mounted) return;
    if (feed != null) {
      setState(() => _feed = feed);
    } else if (force) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Keine neuen Deals geladen – zeige gespeicherte Angebote.'),
        ),
      );
    }
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  String _stamp(DateTime dt) =>
      '${_two(dt.day)}.${_two(dt.month)}., ${_two(dt.hour)}:${_two(dt.minute)} Uhr';

  @override
  Widget build(BuildContext context) {
    final feed = _feed;
    final deals = (feed?.deals ?? const <WeeklyDeal>[])
        .where((d) => _filter == 'Alle' || d.country == _filter)
        .toList()
      ..sort((a, b) =>
          (b.discountPercent ?? 0).compareTo(a.discountPercent ?? 0));

    return RefreshIndicator(
      color: GrenziTheme.orange,
      onRefresh: () => _refreshFeed(force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          const TabHeader(
            title: 'Angebote',
            subtitle: 'Top-Deals aus der Schweiz & Deutschland',
            asset: 'assets/grenzi_angebote.png',
            assetHeight: 68,
          ),
          const SizedBox(height: 10),
          if (feed != null) _buildStatusRow(feed),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            children: ['Alle', 'CH', 'DE'].map((f) {
              final selected = _filter == f;
              final label =
                  f == 'Alle' ? 'Alle' : (f == 'CH' ? 'Schweiz' : 'Deutschland');
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                showCheckmark: false,
                backgroundColor: GrenziTheme.white,
                selectedColor: GrenziTheme.orange,
                side: BorderSide(
                  color: selected
                      ? GrenziTheme.orange
                      : GrenziTheme.borderLight,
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
          const SizedBox(height: 18),
          if (_loading && feed == null)
            _buildLoading()
          else if (deals.isEmpty)
            _buildEmpty()
          else ...[
            Row(
              children: [
                Text(
                  'Top-Deals der Woche',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: GrenziTheme.ink,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: GrenziTheme.ink.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${deals.length}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: GrenziTheme.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Beste Rabatte zuerst. Tippe auf einen Deal für Details.',
              style: TextStyle(color: GrenziTheme.secondaryText, fontSize: 11.5),
            ),
            const SizedBox(height: 10),
            ...deals.map(_buildDealCard),
          ],
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GrenziTheme.orange.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(Icons.auto_stories_outlined,
                    size: 18, color: GrenziTheme.orange),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Alle Wochen-Prospekte findest du im Tab „Prospekte“.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: GrenziTheme.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Schweiz-Deals live von aktionis.ch. Deutschland-Aktionen aus dem laufenden ALDI-SÜD-Prospekt – abgelaufene Aktionen verschwinden automatisch. Preise ohne Gewähr.',
            style: TextStyle(
                color: GrenziTheme.secondaryText, fontSize: 11, height: 1.3),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(OfferFeed feed) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: feed.live ? GrenziTheme.green : GrenziTheme.borderLight,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            feed.live
                ? 'Live von aktionis.ch · ${_stamp(feed.updatedAt)}'
                : 'Stand: ${_stamp(feed.updatedAt)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: GrenziTheme.secondaryText,
            ),
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _refreshFeed(force: true),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.refresh_rounded,
                size: 18, color: GrenziTheme.orange),
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Image.asset('assets/grenzi_idle.png', height: 110, fit: BoxFit.contain),
          const SizedBox(height: 14),
          const CircularProgressIndicator(color: GrenziTheme.orange),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    final isDe = _filter == 'DE';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: GrenziTheme.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: GrenziTheme.cardShadow,
      ),
      child: Column(
        children: [
          Image.asset('assets/grenzi_idle.png', height: 100, fit: BoxFit.contain),
          const SizedBox(height: 8),
          Text(
            isDe
                ? 'Gerade keine aktuellen Deutschland-Deals'
                : 'Gerade keine aktuellen Deals',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: GrenziTheme.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Die Wochen-Prospekte findest du im Tab „Prospekte“ – dort sind alle Händler verlinkt.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: GrenziTheme.secondaryText,
              fontSize: 12.5,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _countryBadge(String country) {
    final isCh = country == 'CH';
    final color = isCh ? GrenziTheme.red : GrenziTheme.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isCh ? 'CH' : 'DE',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  Widget _buildDealCard(WeeklyDeal deal) {
    final isEur = deal.currency == 'EUR';
    final priceText = isEur
        ? '€ ${deal.price.toStringAsFixed(2)}'
        : 'CHF ${deal.price.toStringAsFixed(2)}';
    final oldText = deal.oldPrice == null
        ? null
        : (isEur
            ? '€ ${deal.oldPrice!.toStringAsFixed(2)}'
            : 'CHF ${deal.oldPrice!.toStringAsFixed(2)}');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: GrenziTheme.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: GrenziTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => LinkService.openWithFeedback(context, deal.url),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        deal.store,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: GrenziTheme.orange,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _countryBadge(deal.country),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (deal.discountPercent != null
                                ? GrenziTheme.green
                                : GrenziTheme.secondaryText)
                            .withOpacity(0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        deal.discountPercent != null
                            ? '−${deal.discountPercent} %'
                            : 'Aktion',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: deal.discountPercent != null
                              ? GrenziTheme.green
                              : GrenziTheme.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  deal.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: GrenziTheme.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  deal.detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: GrenziTheme.secondaryText,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      priceText,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: GrenziTheme.green,
                        height: 1,
                      ),
                    ),
                    if (oldText != null) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          oldText,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: GrenziTheme.secondaryText,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (isEur)
                      Text(
                        '≈ CHF ${(deal.price * widget.exchangeRate).toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: GrenziTheme.secondaryText,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.event_outlined,
                        size: 13, color: GrenziTheme.secondaryText),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        deal.validity,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: GrenziTheme.secondaryText,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: GrenziTheme.orange.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Ansehen',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: GrenziTheme.orange,
                            ),
                          ),
                          const SizedBox(width: 1),
                          const Icon(Icons.chevron_right_rounded,
                              size: 16, color: GrenziTheme.orange),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
