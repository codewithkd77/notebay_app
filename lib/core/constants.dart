/// Application-wide constants.
class AppConstants {
  AppConstants._();

  /// Backend base URL — change for production.
  static const String baseUrl = 'https://sellpdf1.onrender.com/api'; // LAN IP for physical device
  // For Android emulator use: 'http://10.0.2.2:5000/api'
  // For physical device use your machine's LAN IP.

  /// Share base URL (landing page served by backend).
  static const String shareBaseUrl = 'https://sellpdf1.onrender.com/share/product';

  /// Razorpay key (test mode).
  static const String razorpayKeyId = 'rzp_test_xxxxxxxxxxxx';

  /// Google OAuth Web client ID (used as serverClientId for mobile ID token).
  static const String googleServerClientId = '862904854735-kqil7718a3t3v1n6leea3u05u768sh9n.apps.googleusercontent.com';

  /// Storage keys
  static const String tokenKey = 'jwt_token';
  static const String userKey = 'user_data';
}
