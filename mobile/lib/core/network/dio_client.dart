import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import '../error/app_exception.dart';

class DioClient {
  late final Dio _dio;

  DioClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: true),
      );
    }
  }

  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return _handleRequest(() => _dio.get(path, queryParameters: queryParameters));
  }

  Future<Response> post(String path, {Object? data}) async {
    return _handleRequest(() => _dio.post(path, data: data));
  }

  Future<Response> patch(String path, {Object? data}) async {
    return _handleRequest(() => _dio.patch(path, data: data));
  }

  Future<Response> delete(String path) async {
    return _handleRequest(() => _dio.delete(path));
  }

  Future<Response> _handleRequest(Future<Response> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  AppException _mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkException('Connection timed out');
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final body = e.response?.data;
        final message = body is Map ? body['error'] ?? 'Server error' : 'Server error';
        if (statusCode == 404) return NotFoundException(message);
        if (statusCode == 422) return ValidationException(message);
        return ServerException(message, statusCode: statusCode);
      default:
        return const ServerException('An unexpected error occurred');
    }
  }
}
