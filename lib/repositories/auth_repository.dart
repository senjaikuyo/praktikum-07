import 'package:dio/dio.dart';

import '../core/secure_storage_service.dart';

class AuthRepository {
  final Dio _dio;
  final SecureStorageService _storage;

  AuthRepository(this._dio, this._storage);

  Future<void> login(String username, String password) async {
    final response = await _dio.post(
      '/auth/login',
      data: {
        'username': username.trim(),
        'password': password,
      },
    );

    final token = response.data?['token']?.toString();
    if (token == null || token.isEmpty) {
      throw Exception('Token otentikasi tidak ditemukan pada respon server.');
    }

    await _storage.saveSession(token: token, username: username.trim());
  }

  Future<String?> checkActiveSession() async {
    final token = await _storage.getToken();
    if (token != null && token.isNotEmpty) {
      return await _storage.getUsername() ?? 'Pengguna Terotentikasi';
    }
    return null;
  }

  Future<String?> getStoredTokenPreview() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return null;
    if (token.length <= 24) return token;
    return '${token.substring(0, 14)}...${token.substring(token.length - 8)}';
  }

  /// Mengirim request uji terproteksi yang menghasilkan HTTP 401
  /// sehingga ditangani otomatis oleh AuthInterceptor.
  Future<void> simulateExpiredToken() async {
    try {
      await _dio.get(
        '/auth/verify-session',
        options: Options(extra: {'simulate401': true}),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        return;
      }
      rethrow;
    }
  }

  Future<void> logout() async => await _storage.clearSession();
}
