import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/grenzi_theme.dart';
import 'screens/onboarding_screen.dart';
import 'screens/main_navigation_screen.dart';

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
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: GrenziTheme.orange)),
      );
    }
    return _isOnboarded ? const MainNavigationScreen() : const OnboardingScreen();
  }
}
