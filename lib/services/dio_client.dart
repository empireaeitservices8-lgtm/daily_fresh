import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../api_endpoints/api_endpoints.dart';
import 'app_logger.dart';
import 'token_storage_service.dart';

/// Centralized Dio HTTP Client for Enterprise API Communications
/// Conforms to Master Prompt API Integration Requirements:
/// - Base URL configuration
/// - Bearer token authorization injection
/// - Detailed structured logging
/// - 401 Session expiry handling
class DioClient {
  static final DioClient _instance = DioClient._internal();
  static DioClient get instance => _instance;

  late final Dio dio;
  VoidCallback? onUnauthorized;

  DioClient._internal({Dio? customDio}) {
    dio = customDio ??
        Dio(
          BaseOptions(
            baseUrl: APIEndPoints.baseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
            sendTimeout: const Duration(seconds: 15),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            followRedirects: true,
            maxRedirects: 5,
            validateStatus: (status) => status != null && status < 500,
          ),
        );

    _setupInterceptors();
  }

  /// Factory for testing with mock Dio
  factory DioClient.withDio(Dio customDio) {
    return DioClient._internal(customDio: customDio);
  }

  void _setupInterceptors() {
    dio.interceptors.clear();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final stopwatch = Stopwatch()..start();
          options.extra['stopwatch'] = stopwatch;

          // Inject Bearer token if not already manually set
          if (!options.headers.containsKey('Authorization')) {
            final token = await TokenStorageService.instance.getAccessToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
              options.extra['tokenInfo'] = 'Bearer ${token.substring(0, token.length > 20 ? 20 : token.length)}...';
            } else {
              options.extra['tokenInfo'] = '(No Token / Unauthenticated)';
            }
          } else {
            options.extra['tokenInfo'] = options.headers['Authorization'].toString();
          }

          AppLogger.i('🌐 [DIO ${options.method}] ${options.uri}\n🔑 [TOKEN] ${options.extra['tokenInfo']}');
          return handler.next(options);
        },
        onResponse: (response, handler) {
          final stopwatch = response.requestOptions.extra['stopwatch'] as Stopwatch?;
          stopwatch?.stop();
          final latency = stopwatch?.elapsed ?? Duration.zero;
          final tokenInfo = response.requestOptions.extra['tokenInfo'] ?? '';

          AppLogger.json(
            '📥 [DIO RESPONSE ${response.statusCode}] ${response.requestOptions.uri}\n🔑 [USED TOKEN] $tokenInfo',
            response.data,
            statusCode: response.statusCode ?? 200,
            latency: latency,
          );

          if (response.statusCode == 401 &&
              response.requestOptions.headers.containsKey('Authorization')) {
            _handleUnauthorized(response.data);
          }

          return handler.next(response);
        },
        onError: (DioException error, handler) {
          final stopwatch = error.requestOptions.extra['stopwatch'] as Stopwatch?;
          stopwatch?.stop();

          AppLogger.w(
            '⚠️ [DIO ERROR] ${error.requestOptions.method} ${error.requestOptions.uri}: ${error.message} (Status: ${error.response?.statusCode})',
          );

          if (error.response?.statusCode == 401 &&
              error.requestOptions.headers.containsKey('Authorization')) {
            _handleUnauthorized(error.response?.data);
          }

          return handler.next(error);
        },
      ),
    );
  }

  void _handleUnauthorized(dynamic data) {
    AppLogger.w('⚠️ [DIO UNAUTHORIZED] Token invalid or expired (401): $data');
    onUnauthorized?.call();
  }

  // HTTP Helper Methods
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return dio.put<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return dio.patch<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return dio.delete<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }
}
