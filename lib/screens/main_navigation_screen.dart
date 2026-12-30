import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../theme/grenzi_theme.dart';
import '../widgets/grenzi_header.dart';
import '../widgets/grenzi_tip_carousel.dart';
import 'angebote_tab.dart';
import 'prospekte_tab.dart';
import 'zoll_tab.dart';
import 'verkehr_tab.dart';
import 'tanken_tab.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0; // Start on Angebote
  int _verkehrRefreshToken = 0;
  double _exchangeRate = 0.9261;
  bool _isLoadingRate = false;
  String _activeCurrency = 'CHF';

  @override
  void initState() {
    super.initState();
    _fetchExchangeRate();
  }

  Future<void> _fetchExchangeRate() async {
    setState(() => _isLoadingRate = true);
    try {
      final res = await http
          .get(Uri.parse(
              'https://v6.exchangerate-api.com/v6/77e851035f91920ec899c579/latest/EUR'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final chf = (data['conversion_rates']?['CHF'] as num?)?.toDouble();
        if (chf != null && chf > 0 && mounted) {
          setState(() {
            _exchangeRate = chf;
          });
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoadingRate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      AngeboteTab(exchangeRate: _exchangeRate),
      const ProspekteTab(),
      ZollTab(exchangeRate: _exchangeRate),
      VerkehrTab(refreshToken: _verkehrRefreshToken),
      TankenTab(
        exchangeRate: _exchangeRate,
        onRefreshRate: _fetchExchangeRate,
        isLoadingRate: _isLoadingRate,
        displayCurrency: _activeCurrency,
        onToggleCurrency: () {
          setState(() {
            _activeCurrency = (_activeCurrency == 'CHF') ? 'EUR' : 'CHF';
          });
        },
      ),
    ];

    return Scaffold(
      backgroundColor: GrenziTheme.background,
      body: Column(
        children: [
          const GrenziHeader(logoSize: 30),
          const GrenziTipCarousel(),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildBottomNavBar() {
    final items = [
      {'icon': Icons.shopping_bag_outlined, 'activeIcon': Icons.shopping_bag, 'label': 'Angebote'},
      {'icon': Icons.auto_stories_outlined, 'activeIcon': Icons.auto_stories, 'label': 'Prospekte'},
      {'icon': Icons.local_police_outlined, 'activeIcon': Icons.local_police, 'label': 'Zoll'},
      {'icon': Icons.directions_car_outlined, 'activeIcon': Icons.directions_car, 'label': 'Stau'},
      {'icon': Icons.local_gas_station_outlined, 'activeIcon': Icons.local_gas_station, 'label': 'Tanken'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: GrenziTheme.white,
        boxShadow: [
          BoxShadow(
            color: GrenziTheme.ink.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(items.length, (index) {
            final isActive = index == _currentIndex;
            final item = items[index];
            return Expanded(
              child: InkWell(
                onTap: () => setState(() {
                  _currentIndex = index;
                  if (index == 3) _verkehrRefreshToken++;
                }),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 3.5px orange top indicator bar
                    Container(
                      height: 3.5,
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: isActive ? GrenziTheme.orange : Colors.transparent,
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Icon(
                      isActive ? item['activeIcon'] as IconData : item['icon'] as IconData,
                      color: isActive ? GrenziTheme.orange : GrenziTheme.ink,
                      size: 24,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item['label'] as String,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                        color: isActive ? GrenziTheme.orange : GrenziTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
