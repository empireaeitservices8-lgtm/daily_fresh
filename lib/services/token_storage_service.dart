import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import 'app_logger.dart';

/// Secure Local Token and Session Storage Service using SharedPreferences
class TokenStorageService {
  static const String _keyAccessToken = 'df_access_token';
  static const String _keyRefreshToken = 'df_refresh_token';
  static const String _keyUserData = 'df_user_data';
  static const String _keySavedUsername = 'df_saved_username';
  static const String _keySavedAt = 'df_saved_at';

  static final TokenStorageService instance = TokenStorageService._internal();
  TokenStorageService._internal();

  Future<SharedPreferences> _getPrefs() async {
    WidgetsFlutterBinding.ensureInitialized();
    return await SharedPreferences.getInstance();
  }

  /// Persist authentication tokens, username, and user model to local device storage
  Future<void> saveAuthSession({
    required String accessToken,
    required String refreshToken,
    required UserModel user,
    String? username,
  }) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_keyAccessToken, accessToken);
      await prefs.setString(_keyRefreshToken, refreshToken);
      await prefs.setString(_keyUserData, jsonEncode(user.toJson()));
      if (username != null && username.isNotEmpty) {
        await prefs.setString(_keySavedUsername, username);
      }
      await prefs.setString(_keySavedAt, DateTime.now().toIso8601String());
      AppLogger.i('💾 Auth tokens and user session saved to storage (User: ${user.name}, Access: ${accessToken.substring(0, 15)}...)');
    } catch (e, stack) {
      AppLogger.e('Failed to save auth session to SharedPreferences', e, stack);
    }
  }

  /// Retrieve saved access token
  Future<String?> getAccessToken() async {
    try {
      final prefs = await _getPrefs();
      final token = prefs.getString(_keyAccessToken);
      if (token != null && token.isNotEmpty) {
        AppLogger.d('🔑 Loaded saved access token from storage: ${token.substring(0, 15)}...');
      }
      return token;
    } catch (e) {
      AppLogger.w('Failed to get saved access token: $e');
      return null;
    }
  }

  /// Retrieve saved refresh token
  Future<String?> getRefreshToken() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getString(_keyRefreshToken);
    } catch (_) {
      return null;
    }
  }

  /// Retrieve saved UserModel
  Future<UserModel?> getSavedUser() async {
    try {
      final prefs = await _getPrefs();
      final userStr = prefs.getString(_keyUserData);
      if (userStr != null && userStr.isNotEmpty) {
        final decoded = jsonDecode(userStr) as Map<String, dynamic>;
        final user = UserModel.fromJson(decoded);
        AppLogger.i('👤 Retrieved saved user profile: ${user.name} (${user.role})');
        return user;
      }
    } catch (e) {
      AppLogger.w('Failed to parse saved user JSON: $e');
    }
    return null;
  }

  /// Retrieve saved username
  Future<String?> getSavedUsername() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getString(_keySavedUsername);
    } catch (_) {
      return null;
    }
  }

  /// Check if a valid session exists in storage
  Future<bool> hasSavedSession() async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) return false;
    if (isJwtExpired(token)) {
      AppLogger.w('⚠️ Saved JWT token is expired');
      return false;
    }
    return true;
  }

  /// Decode JWT payload without external libraries and check if expired
  static bool isJwtExpired(String? token) {
    if (token == null || token.trim().isEmpty) return true;
    try {
      final parts = token.trim().split('.');
      if (parts.length != 3) {
        // Not a 3-part JWT (e.g. test mock token)
        return false;
      }
      String payload = parts[1];
      switch (payload.length % 4) {
        case 2:
          payload += '==';
          break;
        case 3:
          payload += '=';
          break;
        case 1:
          return true;
      }
      final decodedJson = utf8.decode(base64Url.decode(payload));
      final map = jsonDecode(decodedJson);
      if (map is Map<String, dynamic> && map.containsKey('exp')) {
        final exp = map['exp'];
        if (exp is int) {
          final expiry = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
          // If expired or expiring within 15 seconds, consider it expired
          final isExpired = DateTime.now().isAfter(expiry.subtract(const Duration(seconds: 15)));
          if (isExpired) {
            AppLogger.w('⏰ JWT token expired at $expiry (current: ${DateTime.now()})');
          }
          return isExpired;
        }
      }
    } catch (e) {
      AppLogger.w('⚠️ Error parsing JWT token: $e');
      return false;
    }
    return false;
  }

  /// Clear session on explicit logout
  Future<void> clearAuthSession({bool keepUsername = true}) async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_keyAccessToken);
      await prefs.remove(_keyRefreshToken);
      await prefs.remove(_keyUserData);
      await prefs.remove(_keySavedAt);
      if (!keepUsername) {
        await prefs.remove(_keySavedUsername);
      }
      AppLogger.i('🗑️ Auth tokens and session cleared from local storage');
    } catch (e) {
      AppLogger.e('Failed to clear auth session: $e');
    }
  }
}
