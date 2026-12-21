import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  factory ApiException.fromDio(DioException error) {
    final data = error.response?.data;
    if (data is Map<String, dynamic> && data['message'] is String) {
      return ApiException(
        data['message'] as String,
        statusCode: error.response?.statusCode,
      );
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException('Request timed out. Check your connection.');
      case DioExceptionType.connectionError:
        return const ApiException(
          'Cannot reach server. Is the backend running?',
        );
      default:
        return ApiException(
          error.message ?? 'Unexpected network error',
          statusCode: error.response?.statusCode,
        );
    }
  }

  @override
  String toString() => message;
}
