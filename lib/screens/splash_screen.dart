import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/constants.dart';

/// Startup splash shown right after the native launch screen.
///
/// Routes the user to onboarding (first run) or home afterwards, so the
/// original onboarding behaviour is preserved.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _redirect();
  }

  Future<void> _redirect() async {
    final prefs = await SharedPreferences.getInstance();
    final onboardingSeen =
        prefs.getBool(AppConfig.onboardingSeenKey) ?? false;
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      onboardingSeen ? AppRoutes.home : AppRoutes.onboarding,
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}