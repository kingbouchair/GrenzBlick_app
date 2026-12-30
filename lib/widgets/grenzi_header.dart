import 'package:flutter/material.dart';
import '../theme/grenzi_theme.dart';

class GrenziHeader extends StatelessWidget {
  final double logoSize;
  const GrenziHeader({super.key, this.logoSize = 32});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: GrenziTheme.white,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        bottom: 8,
        left: 20,
        right: 20,
      ),
      child: Center(
        child: Image.asset(
          'assets/grenzi_logo_wordmark.png',
          height: logoSize * 2.4,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
