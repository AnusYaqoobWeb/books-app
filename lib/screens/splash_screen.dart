import 'package:flutter/material.dart';

import '../config/constants.dart';

/// DEPRECATED – this screen is no longer part of the navigation flow.
/// Kept only so existing imports (if any) do not break.
@Deprecated('Use onboarding screen or home screen instead')
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Immediately redirect to home so nothing breaks if this is ever pushed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      }
    });
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
