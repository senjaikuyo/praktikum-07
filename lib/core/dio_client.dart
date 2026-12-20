import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'auth_interceptor.dart';
import 'secure_storage_service.dart';

class DioClient {
  late final Dio dio;

  DioClient({
    required SecureStorageService storageService,
    required VoidCallback onSessionExpired,
  }) {
    final baseUrl = (dotenv.isInitialized ? dotenv.env['API_BASE_URL'] : null) ??
        'https://fakestoreapi.com';

    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    final defaultAdapter = dio.httpClientAdapter;
    dio.httpClientAdapter = _SimulatableHttpAdapter(defaultAdapter);

    dio.interceptors.add(
      AuthInterceptor(
        storageService: storageService,
        onSessionExpired: onSessionExpired,
      ),
    );
  }
}

/// Adapter pembungkus untuk mendukung simulasi HTTP 401 Unauthorized
/// agar tetap melewati seluruh pipeline AuthInterceptor (onRequest -> onError).
class _SimulatableHttpAdapter implements HttpClientAdapter {
  final HttpClientAdapter _inner;

  _SimulatableHttpAdapter(this._inner);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.extra['simulate401'] == true) {
      final body = jsonEncode({
        'status': 401,
        'message': 'Unauthorized: Token kedaluwarsa (Simulasi 401)',
      });
      return ResponseBody.fromString(
        body,
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return _inner.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);
}
