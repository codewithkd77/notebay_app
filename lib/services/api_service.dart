import 'package:dio/dio.dart';
import '../core/constants.dart';
import '../services/secure_storage_service.dart';

/// Singleton Dio HTTP client with JWT interceptor.
///
/// Every request automatically attaches the saved JWT as a
/// Bearer token. If the server responds with 401 (expired / invalid),
/// the interceptor clears local storage so the UI can redirect to login.
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late final Dio dio;

  ApiService._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await SecureStorageService.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            await SecureStorageService.clearAll();
          }
          handler.next(error);
        },
      ),
    );
  }
}
