import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/grenzi_theme.dart';
import 'screens/onboarding_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'widgets/grenzi_splash_overlay.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = 'https://ymddwehqifawycwlmtza.supabase.co';
  const supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InltZGR3ZWhxaWZhd3ljd2xtdHphIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTI1MjY0NzAsImV4cCI6MjEwODEwMjQ3MH0.aU6WqtIDSqgBWLkCIz_f3fCnBH5KEnAcuYILQek60gU';

  try {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  } catch (e) {
    debugPrint('Supabase Init Info: $e');
  }

  runApp(const GrenziApp());
}

class GrenziApp extends StatelessWidget {
  const GrenziApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'grenzi.',
      debugShowCheckedModeBanner: false,
      theme: GrenziTheme.lightTheme,
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();
        // Auf Desktop/Tablet: App wie eine klare, zentrierte Spalte zeigen.
        if (MediaQuery.sizeOf(context).width <= 700) return content;
        return ColoredBox(
          color: const Color(0xFFE9EEF5),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: GrenziTheme.ink.withOpacity(0.14),
                        blurRadius: 36,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: content,
                  ),
                ),
              ),
            ),
          ),
        );
      },
      home: const MainGatekeeper(),
    );
  }
}

class MainGatekeeper extends StatefulWidget {
  const MainGatekeeper({super.key});

  @override
  State<MainGatekeeper> createState() => _MainGatekeeperState();
}

class _MainGatekeeperState extends State<MainGatekeeper> {
  bool _isOnboarded = false;
  bool _isLoading = true;
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  Future<void> _checkOnboardingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isOnboarded = prefs.getBool('isOnboarded') ?? false;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/grenzi_idle.png', height: 120, fit: BoxFit.contain),
              const SizedBox(height: 16),
              const CircularProgressIndicator(color: GrenziTheme.orange),
            ],
          ),
        ),
      );
    }
    final content = _isOnboarded ? const MainNavigationScreen() : const OnboardingScreen();
    return Stack(
      children: [
        content,
        if (_showSplash)
          GrenziSplashOverlay(
            onFinished: () {
              if (mounted) setState(() => _showSplash = false);
            },
          ),
      ],
    );
  }
}
