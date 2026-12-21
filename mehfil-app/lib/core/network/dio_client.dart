import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../config/env.dart';
import '../storage/secure_storage_service.dart';
import 'api_endpoints.dart';

final dioClientProvider = Provider<DioClient>((ref) {
  final secureStorage = ref.watch(secureStorageServiceProvider);

  return DioClient(
    secureStorage: secureStorage,
    onSessionExpired: () {
      ref.read(authProvider.notifier).forceLogout();
    },
  );
});

class DioClient {
  DioClient({required this._secureStorage, required this._onSessionExpired}) {
    final baseOptions = BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Content-Type': 'application/json'},
    );

    _dio = Dio(baseOptions);
    // Dedicated Dio instance without interceptors for refresh calls
    _refreshDio = Dio(baseOptions);

    _dio.interceptors.add(
      QueuedInterceptorsWrapper(onRequest: _onRequest, onError: _onError),
    );
  }

  final SecureStorageService _secureStorage;
  final VoidCallback _onSessionExpired;
  late final Dio _dio;
  late final Dio _refreshDio;

  Dio get dio => _dio;

  static const _publicAuthPaths = {
    ApiEndpoints.login,
    ApiEndpoints.register,
    ApiEndpoints.refresh,
  };

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_publicAuthPaths.contains(options.path)) {
      final token = await _secureStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final alreadyRetried = err.requestOptions.extra['_retried'] == true;

    if (statusCode != 401 ||
        _publicAuthPaths.contains(path) ||
        alreadyRetried) {
      return handler.next(err);
    }

    final refreshToken = await _secureStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _secureStorage.clearTokens();
      _onSessionExpired();
      return handler.next(err);
    }

    late final String newAccessToken;

    try {
      final refreshResponse = await _refreshDio.post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: {'refreshToken': refreshToken},
      );

      final data = refreshResponse.data?['data'] as Map<String, dynamic>?;
      final refreshedAccessToken = data?['accessToken'] as String?;
      final refreshedRefreshToken = data?['refreshToken'] as String?;

      if (refreshedAccessToken == null || refreshedRefreshToken == null) {
        throw DioException(requestOptions: err.requestOptions);
      }

      newAccessToken = refreshedAccessToken;

      await _secureStorage.saveTokens(
        accessToken: refreshedAccessToken,
        refreshToken: refreshedRefreshToken,
      );
    } on DioException {
      await _secureStorage.clearTokens();
      _onSessionExpired();
      return handler.next(err);
    }

    final retryOptions = err.requestOptions;
    retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';
    retryOptions.extra['_retried'] = true;

    try {
      final retryResponse = await _dio.fetch<dynamic>(retryOptions);
      return handler.resolve(retryResponse);
    } on DioException catch (retryErr) {
      if (retryErr.response?.statusCode == 401) {
        await _secureStorage.clearTokens();
        _onSessionExpired();
      }
      return handler.next(retryErr);
    }
  }
}
