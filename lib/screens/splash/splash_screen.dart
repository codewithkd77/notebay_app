import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/secure_storage_service.dart';

/// Splash screen that determines which screen to show next
/// (onboarding, login, or home)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkInitialRoute();
  }

  Future<void> _checkInitialRoute() async {
    // Add a small delay for splash screen
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    // Check if onboarding is complete
    final onboardingComplete = await SecureStorageService.isOnboardingComplete();

    if (!onboardingComplete) {
      // Show onboarding
      context.go('/onboarding');
    } else {
      // Check if user is logged in
      final token = await SecureStorageService.getToken();
      
      if (mounted) {
        if (token != null) {
          context.go('/');
        } else {
          context.go('/login');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.picture_as_pdf,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'NoteBay',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Buy and Sell PDF Documents',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 48),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
