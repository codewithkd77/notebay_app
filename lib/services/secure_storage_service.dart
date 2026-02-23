import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/constants.dart';

/// Thin wrapper around FlutterSecureStorage for JWT persistence.
///
/// WHY SECURE STORAGE?
///   SharedPreferences stores data as plain text on disk.
///   FlutterSecureStorage uses the platform Keychain (iOS) or
///   EncryptedSharedPreferences (Android) — both are encrypted at rest.
///   This prevents an attacker with physical device access from
///   reading the JWT token.
class SecureStorageService {
  static const _storage = FlutterSecureStorage();

  // ── Token ────────────────────────────────────────────────
  static Future<void> saveToken(String token) async {
    await _storage.write(key: AppConstants.tokenKey, value: token);
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: AppConstants.tokenKey);
  }

  static Future<void> deleteToken() async {
    await _storage.delete(key: AppConstants.tokenKey);
  }

  // ── User JSON ────────────────────────────────────────────
  static Future<void> saveUser(String userJson) async {
    await _storage.write(key: AppConstants.userKey, value: userJson);
  }

  static Future<String?> getUser() async {
    return await _storage.read(key: AppConstants.userKey);
  }

  // ── Onboarding ───────────────────────────────────────────
  static Future<void> setOnboardingComplete() async {
    await _storage.write(key: 'onboarding_complete', value: 'true');
  }

  static Future<bool> isOnboardingComplete() async {
    final value = await _storage.read(key: 'onboarding_complete');
    return value == 'true';
  }

  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
