import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../core/constants.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/secure_storage_service.dart';

/// Auth state holds the current user + loading/error state.
class AuthState {
  final UserModel? user;
  final bool isLoading;
  final String? error;

  const AuthState({this.user, this.isLoading = false, this.error});

  bool get isAuthenticated => user != null;

  AuthState copyWith({UserModel? user, bool? isLoading, String? error}) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    _loadSavedUser();
  }

  final _api = ApiService().dio;

  /// On app start, try to restore user from secure storage.
  Future<void> _loadSavedUser() async {
    final userJson = await SecureStorageService.getUser();
    final token = await SecureStorageService.getToken();
    if (userJson != null && token != null) {
      final user = UserModel.fromJson(jsonDecode(userJson));
      state = AuthState(user: user);
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _api.post('/auth/register', data: {
        'name': name,
        'email': email,
        'password': password,
      });
      // Signup is OTP-gated now: do not authenticate user until login.
      state = state.copyWith(isLoading: false, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
    }
  }

  Future<void> sendOtp({required String email}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _api.post('/auth/send-otp', data: {'email': email});
      state = state.copyWith(isLoading: false, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
    }
  }

  Future<void> verifyOtp({
    required String email,
    required String token,
    String? name,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _api.post('/auth/verify-otp', data: {
        'email': email,
        'token': token,
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      });
      state = state.copyWith(isLoading: false, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _api.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      final user = UserModel.fromJson(response.data['user']);
      final token = response.data['token'] as String;

      await SecureStorageService.saveToken(token);
      await SecureStorageService.saveUser(jsonEncode(user.toJson()));

      state = AuthState(user: user);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
    }
  }

  Future<void> loginWithGoogle() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: AppConstants.googleServerClientId.isEmpty
            ? null
            : AppConstants.googleServerClientId,
      );
      // Force account chooser every time by clearing previous Google session.
      await googleSignIn.signOut();
      final account = await googleSignIn.signIn();
      if (account == null) {
        throw Exception('Google sign in was cancelled');
      }
      final auth = await account.authentication;

      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Google did not return an ID token');
      }

      final response = await _api.post('/auth/google', data: {
        'idToken': idToken,
      });

      final user = UserModel.fromJson(response.data['user']);
      final token = response.data['token'] as String;

      await SecureStorageService.saveToken(token);
      await SecureStorageService.saveUser(jsonEncode(user.toJson()));

      state = AuthState(user: user);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
    }
  }

  Future<void> logout() async {
    await SecureStorageService.clearAll();
    state = const AuthState();
  }

  /// Update user data in state and storage
  Future<void> updateUser(UserModel user) async {
    await SecureStorageService.saveUser(jsonEncode(user.toJson()));
    state = AuthState(user: user);
  }

  /// Refresh user data from server
  Future<void> refreshUser() async {
    if (state.user == null) return;
    
    try {
      final response = await _api.get('/user/profile');
      final user = UserModel.fromJson(response.data);
      await updateUser(user);
    } catch (e) {
      // Silently fail - user data remains unchanged
    }
  }

  String _extractError(dynamic e) {
    if (e is Exception) {
      try {
        // Dio errors have response.data.error
        final dynamic dioErr = e;
        return dioErr.response?.data?['error']?.toString() ?? e.toString();
      } catch (_) {}
    }
    return e.toString();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(),
);


