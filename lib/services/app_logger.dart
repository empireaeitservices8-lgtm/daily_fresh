import 'dart:convert';
import 'package:logger/logger.dart';

/// Centralized Application Logger using package:logger
class AppLogger {
  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 5,
      lineLength: 85,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  static void d(String message) => _logger.d(message);
  static void i(String message) => _logger.i(message);
  static void w(String message) => _logger.w(message);
  static void e(String message, [dynamic error, StackTrace? stackTrace]) =>
      _logger.e(message, error: error, stackTrace: stackTrace);

  /// Formats and logs raw or decoded JSON payloads with pretty indentation
  static void json(
    String title,
    dynamic data, {
    int statusCode = 200,
    Duration? latency,
  }) {
    String formatted;
    try {
      if (data is Map || data is List) {
        formatted = const JsonEncoder.withIndent('  ').convert(data);
      } else if (data is String) {
        if (data.trim().isEmpty) {
          formatted = '(empty response body)';
        } else {
          try {
            final parsed = jsonDecode(data);
            formatted = const JsonEncoder.withIndent('  ').convert(parsed);
          } catch (_) {
            formatted = data;
          }
        }
      } else {
        formatted = data?.toString() ?? 'null';
      }
    } catch (_) {
      formatted = (data != null && data.toString().trim().isNotEmpty)
          ? data.toString()
          : '(empty response body)';
    }

    final lat = latency != null ? ' (Latency: ${latency.inMilliseconds}ms)' : '';
    final msg = '$title$lat\n$formatted';

    if (statusCode >= 200 && statusCode < 300) {
      _logger.i(msg);
    } else {
      _logger.w(msg);
    }
  }
}

