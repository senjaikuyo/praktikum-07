import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'secure_storage_service.dart';

class AuthInterceptor extends Interceptor {
  final SecureStorageService storageService;
  final VoidCallback onSessionExpired;

  AuthInterceptor({
    required this.storageService,
    required this.onSessionExpired,
  });

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await storageService.getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    if (kDebugMode) {
      debugPrint(
        '[AUTH HTTP ${options.method}] ${options.uri} | Token Attached: ${token != null && token.isNotEmpty}',
      );
    }
    return handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401 &&
        !err.requestOptions.path.contains('/auth/login')) {
      if (kDebugMode) {
        debugPrint(
          '[SESSION EXPIRED] HTTP 401 terdeteksi. Membersihkan sesi lokal...',
        );
      }
      await storageService.clearSession();
      onSessionExpired();
    }
    return handler.next(err);
  }
}
