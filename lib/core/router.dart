import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/seller/upload_pdf_screen.dart';
import '../screens/buyer/product_detail_screen.dart';
import '../screens/buyer/purchase_history_screen.dart';
import '../screens/buyer/pdf_viewer_screen.dart';
import '../screens/profile/earnings_screen.dart';

/// GoRouter configuration — single profile, no roles.
///
/// ROUTING LOGIC:
/// - Unauthenticated → redirect to /login (but remember deep link destination)
/// - Authenticated → home screen with bottom nav (browse, my pdfs, purchases, earnings)
/// - Deep links:
///   - notebay://product/<id>  →  /product/<id>
///   - http://<host>/share/product/<id>  →  /product/<id>
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      // Normalize custom-scheme deep links:
      // notebay://product/<id> -> /product/<id>
      final uri = state.uri;
      if (uri.scheme == 'notebay' &&
          uri.host == 'product' &&
          uri.pathSegments.isNotEmpty) {
        return '/product/${uri.pathSegments.first}';
      }

      final isLoggedIn = auth.isAuthenticated;
      final isLoginRoute = state.matchedLocation == '/login';
      final isRegisterRoute = state.matchedLocation == '/register';
      final isSplashRoute = state.matchedLocation == '/splash';
      final isOnboardingRoute = state.matchedLocation == '/onboarding';

      // Allow splash and onboarding screens to always load
      if (isSplashRoute || isOnboardingRoute) return null;

      if (!isLoggedIn && !isLoginRoute && !isRegisterRoute) {
        return '/login';
      }
      if (isLoggedIn && (isLoginRoute || isRegisterRoute)) {
        return '/';
      }
      return null;
    },
    routes: [
      // Splash screen
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Onboarding screen
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Unified home
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),

      // Auth
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Upload
      GoRoute(
        path: '/upload',
        builder: (context, state) => const UploadPdfScreen(),
      ),

      // Product detail + buy (also the deep link target)
      GoRoute(
        path: '/product/:id',
        builder: (context, state) => ProductDetailScreen(
          productId: state.pathParameters['id']!,
        ),
      ),

      // Deep link from HTTP: http://<host>/share/product/<id>
      // GoRouter matches this and extracts the id.
      GoRoute(
        path: '/share/product/:id',
        redirect: (context, state) =>
            '/product/${state.pathParameters['id']}',
      ),

      // Purchase history
      GoRoute(
        path: '/purchases',
        builder: (context, state) => const PurchaseHistoryScreen(),
      ),

      // PDF viewer
      GoRoute(
        path: '/pdf-viewer/:id',
        builder: (context, state) => PdfViewerScreen(
          productId: state.pathParameters['id']!,
        ),
      ),

      // Earnings screen
      GoRoute(
        path: '/earnings',
        builder: (context, state) => const EarningsScreen(),
      ),
    ],
  );
});
