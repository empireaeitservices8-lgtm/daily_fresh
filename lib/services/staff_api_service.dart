import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../api_endpoints/api_endpoints.dart';
import '../models/checklist_model.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';
import 'app_logger.dart';
import 'token_storage_service.dart';

/// Staff API Service Contract & Real Backend Client
///
/// Postman Collection: StoreAutoPilot - Staff API Collection
/// Base URL: https://task001.pythonanywhere.com/api/v1
///
/// DOCUMENTED BACKEND CONTRACTS:
/// - POST /api/v1/auth/login/ -> Authenticate staff & retrieve JWT access and refresh token
/// - GET  /api/v1/auth/me/ -> Retrieve logged-in staff profile with branch and department
/// - GET  /api/v1/dashboard/summary/ -> Retrieve staff dashboard summary (compliance, pending, arrears)
/// - GET  /api/v1/notifications/ -> Retrieve active alerts and notifications
/// - POST /api/v1/notifications/{id}/mark_read/ -> Mark notification as read
/// - GET  /api/v1/tasks/pending/ -> Retrieve pending assigned tasks queue
/// - GET  /api/v1/tasks/{id}/ -> Retrieve full task details
/// - POST /api/v1/tasks/{id}/submit/ -> Submit task execution notes and proof
/// - GET  /api/v1/tasks/?status=completed -> Retrieve completed tasks list
/// - GET  /api/v1/checklists/template/ -> Retrieve active department SOP checklist template
/// - GET  /api/v1/checklists/?tab=pending -> Retrieve pending checklist instances
/// - GET  /api/v1/checklists/{id}/ -> Retrieve specific checklist instance details
/// - POST /api/v1/checklists/{id}/submit/ -> Submit daily checklist answers
/// - GET  /api/v1/checklists/?tab=completed -> Retrieve completed checklist instances
/// - GET  /api/v1/section-arrangements/?branch={id}&date={date} -> Check morning visual photo uploads
/// - POST /api/v1/sections/arrangement/ -> Upload section arrangement photos (Module 8)
/// - POST /api/v1/section-arrangements/{id}/upload_images/ -> Append images to existing display
/// - GET  /api/v1/register-types/ -> List available statutory register types (Module 9)
/// - POST /api/v1/registers/upload/ -> Submit daily register log and balances
/// - GET  /api/v1/register-submissions/ -> List submitted registers
/// - GET  /api/v1/arrears/ -> View locked arrears items
/// - POST /api/v1/arrears/{id}/request_override/ -> Request unlock override for locked item
class LoginResponseRecord {
  final int statusCode;
  final bool isSuccess;
  final String url;
  final String requestUsername;
  final String rawBody;
  final Map<String, dynamic>? jsonBody;
  final String? errorMessage;
  final Duration latency;
  final DateTime timestamp;
  final UserModel? user;

  const LoginResponseRecord({
    required this.statusCode,
    required this.isSuccess,
    required this.url,
    required this.requestUsername,
    required this.rawBody,
    this.jsonBody,
    this.errorMessage,
    required this.latency,
    required this.timestamp,
    this.user,
  });

  String get prettyJson {
    try {
      if (jsonBody != null) {
        return const JsonEncoder.withIndent('  ').convert(jsonBody);
      }
      final decoded = jsonDecode(rawBody);
      return const JsonEncoder.withIndent('  ').convert(decoded);
    } catch (_) {
      return rawBody;
    }
  }
}

abstract class StaffApiService {
  String get baseUrl;
  String? get accessToken;
  set accessToken(String? val);
  String? get refreshToken;
  set refreshToken(String? val);
  LoginResponseRecord? get lastLoginResponse;
  VoidCallback? get onUnauthorized;
  set onUnauthorized(VoidCallback? callback);

  Future<LoginResponseRecord> performLoginCall({required String username, required String password});
  Future<UserModel> login({required String username, required String password});
  Future<Map<String, dynamic>?> fetchBiometricStatus({String? deviceId});
  Future<Map<String, dynamic>?> registerBiometric({
    required String deviceId,
    required String deviceName,
    String? biometricKey,
  });
  Future<LoginResponseRecord> loginWithBiometric({
    required String deviceId,
    required String biometricKey,
  });
  Future<bool> disableBiometric({String? deviceId});
  Future<bool> restoreSessionFromStorage();
  void clearTokens();
  Future<Map<String, dynamic>?> getStaffProfile();
  Future<bool> changePassword({required String oldPassword, required String newPassword});
  Future<Map<String, dynamic>?> fetchStaffDashboard();
  Future<Map<String, dynamic>?> fetchDashboardSummary();
  Future<Map<String, dynamic>?> fetchStaffDisplayUpdates();
  Future<Map<String, dynamic>?> fetchStaffDailyOperations();
  Future<Map<String, dynamic>?> fetchStaffArrearsReport();
  Future<List<Map<String, dynamic>>> fetchNotifications({String? category});
  Future<bool> markNotificationAsRead(String id);
  Future<bool> markAllNotificationsRead();
  Future<List<TaskItem>> fetchTasks({String? status, String? level});
  Future<List<TaskItem>> fetchPendingTasks();
  Future<TaskItem?> fetchTaskDetails(dynamic id);
  Future<Map<String, dynamic>?> fetchStaffTaskSubmission(dynamic taskId);
  Future<List<TaskItem>> getStaffTasks({required String employeeId});
  Future<bool> submitTask({required String taskId, required Map<String, dynamic> data});
  Future<bool> submitTaskProof({required String taskId, required String details, List<String> files = const []});
  Future<bool> deleteTask({required dynamic taskId});
  Future<Map<String, dynamic>?> fetchStaffChecklist();
  Future<Map<String, dynamic>?> createTodayStaffChecklist();
  Future<Map<String, dynamic>?> fetchChecklistTemplate();
  Future<List<Map<String, dynamic>>> fetchChecklists({String tab = 'pending', String? date});
  Future<Map<String, dynamic>?> fetchChecklistDetail(dynamic id);
  Future<List<Map<String, dynamic>>> fetchPendingChecklists();
  Future<bool> submitChecklist({required String checklistId, required Map<String, dynamic> data});
  Future<List<Map<String, dynamic>>> fetchRegisterTypes();
  Future<List<Map<String, dynamic>>> fetchRegisterSubmissions();
  Future<Map<String, dynamic>?> createRegisterSubmission({required Map<String, dynamic> data});
  Future<bool> uploadRegisterImages({required dynamic registerSubmissionId, required List<String> filePaths});
  Future<List<Map<String, dynamic>>> fetchSectionArrangements({int branch = 1, String? date});
  Future<Map<String, dynamic>?> createSectionArrangement({
    required dynamic branchId,
    required String date,
    required List<String> departments,
    List<String> imagePaths = const [],
  });
  Future<bool> uploadSectionArrangementImages({required dynamic arrangementId, required List<String> imagePaths});
  Future<List<Map<String, dynamic>>> fetchMyBranches();
  Future<List<Map<String, dynamic>>> fetchMyDepartments();
  Future<Map<String, dynamic>?> fetchOwnUserRecord(int userId);
  Future<bool> requestArrearsOverride({required String arrearsId, required String reason});
  Future<bool> requestPasswordReset({required String identifier});
  Future<List<ChecklistItem>> getChecklists({required String department});
  Future<bool> submitDisplayArrangement({required Map<String, dynamic> data});
  Future<bool> submitRegister({required Map<String, dynamic> data});
  Future<bool> createTaskByGM({required Map<String, dynamic> data});
  Future<bool> reassignTaskByGM({required String taskId, required Map<String, dynamic> data});
  Future<bool> approveArrearsByGM({required String reportId});
}

class LiveStaffApiService implements StaffApiService {
  static final LiveStaffApiService _instance = LiveStaffApiService._internal();
  factory LiveStaffApiService() => _instance;
  LiveStaffApiService._internal();

  @override
  final String baseUrl = APIEndPoints.baseUrl;

  @override
  String? accessToken;
  @override
  String? refreshToken;

  Map<String, dynamic>? lastUserPayload;
  Map<String, dynamic>? lastDashboardSummary;
  List<Map<String, dynamic>> lastNotifications = [];
  Map<String, dynamic>? lastChecklistTemplate;
  List<Map<String, dynamic>> lastPendingChecklists = [];
  List<Map<String, dynamic>> lastRegisterTypes = [];
  List<Map<String, dynamic>> lastSectionArrangements = [];

  HttpClient _createHttpClient() {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 6);
    return client;
  }

  @override
  LoginResponseRecord? lastLoginResponse;

  @override
  VoidCallback? onUnauthorized;

  void _handleUnauthorized(dynamic decoded) {
    AppLogger.w('🔒 [API 401 UNAUTHORIZED] Token invalid or expired (401): $decoded');
    onUnauthorized?.call();
  }

  Future<Map<String, dynamic>?> _get(String endpoint) async {
    final sw = Stopwatch()..start();
    try {
      final client = _createHttpClient();
      final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
      final uri = Uri.parse('$baseUrl$path');
      final tokenInfo = (accessToken != null && accessToken!.isNotEmpty)
          ? 'Bearer $accessToken'
          : '(No Token / Unauthenticated)';
      AppLogger.i('🌐 [API GET REQUEST] $uri\n🔑 [ACCESS TOKEN] $tokenInfo');
      final req = await client.getUrl(uri);
      req.headers.set('Accept', 'application/json');
      if (accessToken != null && accessToken!.isNotEmpty) {
        req.headers.set('Authorization', 'Bearer $accessToken');
      }
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      sw.stop();
      dynamic decoded;
      try {
        decoded = body.isNotEmpty ? jsonDecode(body) : {};
      } catch (_) {
        decoded = body;
      }
      AppLogger.json('📥 [API GET RESPONSE ${res.statusCode}] $uri\n🔑 [USED TOKEN] $tokenInfo', decoded, statusCode: res.statusCode, latency: sw.elapsed);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        if (body.isEmpty) return {};
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is List) return {'results': decoded};
      } else if (res.statusCode == 301 || res.statusCode == 302 || res.statusCode == 307 || res.statusCode == 308) {
        final location = res.headers.value(HttpHeaders.locationHeader);
        if (location != null && location.isNotEmpty) {
          final redirectUri = location.startsWith('http')
              ? Uri.parse(location)
              : Uri.parse('$baseUrl${location.startsWith('/') ? location : '/$location'}');
          AppLogger.i('↪️ [API REDIRECT ${res.statusCode}] Following redirect to $redirectUri');
          final redReq = await client.getUrl(redirectUri);
          redReq.headers.set('Accept', 'application/json');
          if (accessToken != null && accessToken!.isNotEmpty) {
            redReq.headers.set('Authorization', 'Bearer $accessToken');
          }
          final redRes = await redReq.close();
          final redBody = await redRes.transform(utf8.decoder).join();
          dynamic redDecoded;
          try {
            redDecoded = redBody.isNotEmpty ? jsonDecode(redBody) : {};
          } catch (_) {
            redDecoded = redBody;
          }
          AppLogger.json('📥 [API REDIRECT GET RESPONSE ${redRes.statusCode}] $redirectUri\n🔑 [USED TOKEN] $tokenInfo', redDecoded, statusCode: redRes.statusCode, latency: sw.elapsed);
          if (redRes.statusCode >= 200 && redRes.statusCode < 300) {
            if (redBody.isEmpty) return {};
            if (redDecoded is Map<String, dynamic>) return redDecoded;
            if (redDecoded is List) return {'results': redDecoded};
          }
        }
      } else if (res.statusCode == 401 || (decoded is Map && decoded['code'] == 'token_not_valid')) {
        if (!endpoint.contains('/auth/login/')) {
          _handleUnauthorized(decoded);
        }
        return null;
      }
    } catch (e) {
      sw.stop();
      AppLogger.w('⚠️ [API GET ERROR] $endpoint: $e');
    }
    return null;
  }

  Future<bool> _delete(String endpoint) async {
    final sw = Stopwatch()..start();
    try {
      final client = _createHttpClient();
      final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
      final uri = Uri.parse('$baseUrl$path');
      final tokenInfo = (accessToken != null && accessToken!.isNotEmpty)
          ? 'Bearer $accessToken'
          : '(No Token / Unauthenticated)';
      AppLogger.i('🌐 [API DELETE REQUEST] $uri\n🔑 [ACCESS TOKEN] $tokenInfo');
      final req = await client.deleteUrl(uri);
      req.headers.set('Accept', 'application/json');
      if (accessToken != null && accessToken!.isNotEmpty) {
        req.headers.set('Authorization', 'Bearer $accessToken');
      }
      final res = await req.close();
      sw.stop();
      AppLogger.i('📥 [API DELETE RESPONSE ${res.statusCode}] $uri (Latency: ${sw.elapsedMilliseconds}ms)');
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      sw.stop();
      AppLogger.w('⚠️ [API DELETE ERROR] $endpoint: $e');
      return false;
    }
  }

  @override
  Future<bool> deleteTask({required dynamic taskId}) async {
    final cleanId = taskId.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    return await _delete(APIEndPoints.deleteTask(cleanId));
  }

  Future<Map<String, dynamic>?> _post(String endpoint, dynamic payload) async {
    final sw = Stopwatch()..start();
    try {
      final client = _createHttpClient();
      final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
      final uri = Uri.parse('$baseUrl$path');
      final tokenInfo = (accessToken != null && accessToken!.isNotEmpty)
          ? 'Bearer $accessToken'
          : '(No Token / Unauthenticated)';
      AppLogger.i('🌐 [API POST REQUEST] $uri\n🔑 [ACCESS TOKEN] $tokenInfo');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.headers.set('Accept', 'application/json');
      if (accessToken != null && accessToken!.isNotEmpty) {
        req.headers.set('Authorization', 'Bearer $accessToken');
      }
      req.write(jsonEncode(payload));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      sw.stop();
      dynamic decoded;
      try {
        decoded = body.isNotEmpty ? jsonDecode(body) : {};
      } catch (_) {
        decoded = body;
      }
      AppLogger.json('📥 [API POST RESPONSE ${res.statusCode}] $uri\n🔑 [USED TOKEN] $tokenInfo', decoded, statusCode: res.statusCode, latency: sw.elapsed);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        if (body.isEmpty) return {};
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is List) return {'results': decoded};
      } else if (res.statusCode == 301 || res.statusCode == 302 || res.statusCode == 307 || res.statusCode == 308) {
        final location = res.headers.value(HttpHeaders.locationHeader);
        if (location != null && location.isNotEmpty) {
          final redirectUri = location.startsWith('http')
              ? Uri.parse(location)
              : Uri.parse('$baseUrl${location.startsWith('/') ? location : '/$location'}');
          AppLogger.i('↪️ [API REDIRECT ${res.statusCode}] Following redirect to $redirectUri');
          final redReq = await client.postUrl(redirectUri);
          redReq.headers.contentType = ContentType.json;
          redReq.headers.set('Accept', 'application/json');
          if (accessToken != null && accessToken!.isNotEmpty) {
            redReq.headers.set('Authorization', 'Bearer $accessToken');
          }
          redReq.write(jsonEncode(payload));
          final redRes = await redReq.close();
          final redBody = await redRes.transform(utf8.decoder).join();
          dynamic redDecoded;
          try {
            redDecoded = redBody.isNotEmpty ? jsonDecode(redBody) : {};
          } catch (_) {
            redDecoded = redBody;
          }
          AppLogger.json('📥 [API REDIRECT POST RESPONSE ${redRes.statusCode}] $redirectUri\n🔑 [USED TOKEN] $tokenInfo', redDecoded, statusCode: redRes.statusCode, latency: sw.elapsed);
          if (redRes.statusCode >= 200 && redRes.statusCode < 300) {
            if (redBody.isEmpty) return {};
            if (redDecoded is Map<String, dynamic>) return redDecoded;
            if (redDecoded is List) return {'results': redDecoded};
          }
        }
      } else if (res.statusCode == 401 || (decoded is Map && decoded['code'] == 'token_not_valid')) {
        if (!endpoint.contains('/auth/login/')) {
          _handleUnauthorized(decoded);
        }
        return null;
      }
    } catch (e) {
      sw.stop();
      AppLogger.w('⚠️ [API POST ERROR] $endpoint: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> _postMultipart(
    String endpoint,
    Map<String, dynamic> fields, {
    String fileFieldName = 'files',
    List<String> filePaths = const [],
  }) async {
    final existingPaths = filePaths
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .toList();
    if (existingPaths.isEmpty) {
      return await _post(endpoint, fields);
    }

    final sw = Stopwatch()..start();
    try {
      final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
      final url = '$baseUrl$path';
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          if (accessToken != null && accessToken!.isNotEmpty)
            'Authorization': 'Bearer $accessToken',
        },
      ));

      final formMap = <String, dynamic>{};
      fields.forEach((k, v) {
        if (v != null) {
          formMap[k] = (v is List || v is Map) ? jsonEncode(v) : v.toString();
        }
      });

      final multipartFiles = <MultipartFile>[];
      for (final filePath in existingPaths) {
        multipartFiles.add(await MultipartFile.fromFile(filePath));
      }
      if (multipartFiles.length == 1) {
        formMap[fileFieldName] = multipartFiles.first;
      } else if (multipartFiles.length > 1) {
        formMap[fileFieldName] = multipartFiles;
      }

      AppLogger.i('📤 [API MULTIPART POST] $url (${existingPaths.length} file(s))');
      final response = await dio.post(
        url,
        data: FormData.fromMap(formMap),
        options: Options(validateStatus: (status) => status != null && status < 500),
      );
      sw.stop();

      final status = response.statusCode ?? 0;
      AppLogger.json(
        '📥 [API MULTIPART RESPONSE $status] $url',
        response.data,
        statusCode: status,
        latency: sw.elapsed,
      );

      if (status >= 200 && status < 300) {
        if (response.data is Map<String, dynamic>) {
          return response.data as Map<String, dynamic>;
        }
        if (response.data is List) return {'results': response.data};
        return {'status': 'ok'};
      } else if (status == 401) {
        _handleUnauthorized(response.data);
      }
    } catch (e) {
      sw.stop();
      AppLogger.w('⚠️ [API MULTIPART ERROR] $endpoint: $e');
    }
    return null;
  }

  @override
  Future<bool> restoreSessionFromStorage() async {
    try {
      final token = await TokenStorageService.instance.getAccessToken();
      final refresh = await TokenStorageService.instance.getRefreshToken();
      if (token != null && token.isNotEmpty) {
        accessToken = token;
        refreshToken = refresh;
        AppLogger.i('🔄 Session restored from persistent storage with access token');
        return true;
      }
    } catch (e) {
      AppLogger.w('Failed to restore session from storage: $e');
    }
    return false;
  }

  @override
  void clearTokens() {
    accessToken = null;
    refreshToken = null;
    lastUserPayload = null;
    lastLoginResponse = null;
  }

  @override
  Future<LoginResponseRecord> performLoginCall({
    required String username,
    required String password,
  }) async {
    final u = username.trim().toLowerCase();
    final p = password.trim();
    final loginUri = Uri.parse('$baseUrl${APIEndPoints.login}');

    if (u.isEmpty || p.isEmpty) {
      final rec = LoginResponseRecord(
        statusCode: 400,
        isSuccess: false,
        url: loginUri.toString(),
        requestUsername: username,
        rawBody: '{"detail": "Please enter both username/employee ID and password."}',
        jsonBody: const {'detail': 'Please enter both username/employee ID and password.'},
        errorMessage: 'Please enter both username/employee ID and password.',
        latency: Duration.zero,
        timestamp: DateTime.now(),
      );
      lastLoginResponse = rec;
      return rec;
    }

    AppLogger.i('🚀 [LOGIN API REQUEST] POST $loginUri (Account: $username)');
    return await _executeAuthPost(
      loginUri,
      {'username': username.trim(), 'password': p},
      requestLabel: username.trim(),
    );
  }

  @override
  Future<LoginResponseRecord> loginWithBiometric({
    required String deviceId,
    required String biometricKey,
  }) async {
    final bioUri = Uri.parse('$baseUrl${APIEndPoints.biometricLogin}');
    AppLogger.i('👆 [BIOMETRIC LOGIN REQUEST] POST $bioUri (Device: $deviceId)');
    return await _executeAuthPost(
      bioUri,
      {
        'device_id': deviceId,
        'biometric_key': biometricKey,
      },
      requestLabel: deviceId,
    );
  }

  Future<LoginResponseRecord> _executeAuthPost(
    Uri uri,
    Map<String, dynamic> payload, {
    required String requestLabel,
  }) async {
    final sw = Stopwatch()..start();
    try {
      final client = _createHttpClient();
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.headers.set('Accept', 'application/json');
      req.write(jsonEncode(payload));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      sw.stop();

      Map<String, dynamic>? decodedMap;
      dynamic rawDecoded;
      try {
        rawDecoded = jsonDecode(body);
        if (rawDecoded is Map<String, dynamic>) {
          decodedMap = rawDecoded;
        }
      } catch (_) {
        rawDecoded = body;
      }

      AppLogger.json(
        '📥 [AUTH API RESPONSE ${res.statusCode}] POST $uri',
        rawDecoded,
        statusCode: res.statusCode,
        latency: sw.elapsed,
      );

      if (res.statusCode == 200 && decodedMap != null) {
        accessToken = decodedMap['access'];
        refreshToken = decodedMap['refresh'];
        AppLogger.i('🔑 [AUTHENTICATED ACCESS TOKEN RECEIVED]\nBearer $accessToken\n🔄 [REFRESH TOKEN]\n$refreshToken');
        final userData = (decodedMap['user'] is Map<String, dynamic>)
            ? decodedMap['user'] as Map<String, dynamic>
            : <String, dynamic>{};
        lastUserPayload = userData;

        final userModel = UserModel.fromApi(userData.isNotEmpty ? userData : decodedMap);
        final resolvedUsername =
            userModel.username.isNotEmpty ? userModel.username : requestLabel;

        await TokenStorageService.instance.saveAuthSession(
          accessToken: accessToken!,
          refreshToken: refreshToken ?? '',
          user: userModel,
          username: resolvedUsername,
        );
        AppLogger.i('🔐 Auth tokens and user session saved locally for $resolvedUsername');

        final rec = LoginResponseRecord(
          statusCode: 200,
          isSuccess: true,
          url: uri.toString(),
          requestUsername: resolvedUsername,
          rawBody: body,
          jsonBody: decodedMap,
          latency: sw.elapsed,
          timestamp: DateTime.now(),
          user: userModel,
        );
        lastLoginResponse = rec;
        return rec;
      } else {
        final errorDetail = decodedMap?['detail'] ??
            decodedMap?['message'] ??
            (rawDecoded is String && rawDecoded.isNotEmpty
                ? rawDecoded
                : 'Authentication failed (${res.statusCode})');

        final rec = LoginResponseRecord(
          statusCode: res.statusCode,
          isSuccess: false,
          url: uri.toString(),
          requestUsername: requestLabel,
          rawBody: body,
          jsonBody: decodedMap,
          errorMessage: errorDetail.toString(),
          latency: sw.elapsed,
          timestamp: DateTime.now(),
        );
        lastLoginResponse = rec;
        return rec;
      }
    } catch (e) {
      sw.stop();
      AppLogger.e('❌ [AUTH API EXCEPTION]: $e');

      String friendlyError = 'Network error: $e';
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('failed host lookup') ||
          errStr.contains('no address associated with hostname') ||
          errStr.contains('errno = 7') ||
          errStr.contains('socketexception')) {
        friendlyError =
            'Unable to connect to server. Please check your internet connection or Wi-Fi network and try again.';
      } else if (errStr.contains('timed out') || errStr.contains('timeoutexception')) {
        friendlyError =
            'Server request timed out. Please check your internet connection and retry.';
      } else if (errStr.contains('connection refused')) {
        friendlyError =
            'Unable to reach server. Please ensure the backend service is running and accessible.';
      }

      final rec = LoginResponseRecord(
        statusCode: 0,
        isSuccess: false,
        url: uri.toString(),
        requestUsername: requestLabel,
        rawBody: '{"error": "${e.toString().replaceAll('"', '\\"')}"}',
        errorMessage: friendlyError,
        latency: sw.elapsed,
        timestamp: DateTime.now(),
      );
      lastLoginResponse = rec;
      return rec;
    }
  }

  @override
  Future<Map<String, dynamic>?> fetchBiometricStatus({String? deviceId}) async {
    return await _get(APIEndPoints.biometricStatus(deviceId: deviceId));
  }

  @override
  Future<Map<String, dynamic>?> registerBiometric({
    required String deviceId,
    required String deviceName,
    String? biometricKey,
  }) async {
    final payload = <String, dynamic>{
      'device_id': deviceId,
      'device_name': deviceName,
      if (biometricKey != null && biometricKey.isNotEmpty)
        'biometric_key': biometricKey,
    };
    return await _post(APIEndPoints.biometricRegister, payload);
  }

  @override
  Future<bool> disableBiometric({String? deviceId}) async {
    final payload = <String, dynamic>{
      if (deviceId != null && deviceId.trim().isNotEmpty)
        'device_id': deviceId.trim(),
    };
    final res = await _post(APIEndPoints.biometricDisable, payload);
    return res != null;
  }

  @override
  Future<UserModel> login({required String username, required String password}) async {
    final record = await performLoginCall(username: username, password: password);
    if (record.isSuccess && record.user != null) {
      return record.user!;
    }
    throw Exception(record.errorMessage ?? 'Authentication failed. Please verify credentials.');
  }

  @override
  Future<Map<String, dynamic>?> getStaffProfile() async {
    final res = await _get(APIEndPoints.me);
    return res;
  }

  @override
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final res = await _post(APIEndPoints.changePassword, {
      'old_password': oldPassword,
      'new_password': newPassword,
    });
    return res != null;
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffDashboard() async {
    final res = await _get(APIEndPoints.staffDashboard);
    if (res != null) {
      lastDashboardSummary = res;
    }
    return res;
  }

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary() async {
    final res = await _get(APIEndPoints.dashboardSummary);
    if (res != null) {
      lastDashboardSummary = res;
    }
    return res;
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffDisplayUpdates() async {
    return await _get(APIEndPoints.staffDisplayUpdates);
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffDailyOperations() async {
    return await _get(APIEndPoints.staffDailyOperations);
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffArrearsReport() async {
    return await _get(APIEndPoints.staffArrearsReport);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications({String? category}) async {
    final res = await _get(APIEndPoints.notificationsFiltered(category: category));
    if (res != null && res['results'] is List) {
      lastNotifications = List<Map<String, dynamic>>.from(res['results']);
      return lastNotifications;
    }
    return [];
  }

  @override
  Future<bool> markNotificationAsRead(String id) async {
    final res = await _post(APIEndPoints.markNotificationRead(id), {});
    return res != null;
  }

  @override
  Future<bool> markAllNotificationsRead() async {
    final res = await _post(APIEndPoints.markAllNotificationsRead, {});
    return res != null;
  }

  @override
  Future<List<TaskItem>> fetchTasks({String? status, String? level}) async {
    final List<TaskItem> tasks = [];
    final String endpoint = APIEndPoints.tasksFiltered(status: status, level: level);
    try {
      var res = await _get(endpoint);
      if (res == null && level != null && level.isNotEmpty) {
        final fallback = status != null && status.isNotEmpty && status != 'all'
            ? APIEndPoints.tasksByStatus(status)
            : APIEndPoints.tasks;
        res = await _get(fallback);
      }
      List rawList = [];
      if (res != null) {
        if (res['results'] is List) {
          rawList = res['results'] as List;
        } else if (res['data'] is List) {
          rawList = res['data'] as List;
        } else if (res['tasks'] is List) {
          rawList = res['tasks'] as List;
        }
      }
      final defaultStatus = status == 'completed'
          ? TaskStatus.completed
          : (status == 'inprogress' || status == 'in_progress'
              ? TaskStatus.inProgress
              : (status == 'overdue' ? TaskStatus.overdue : TaskStatus.pending));

      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          final t = _mapJsonToTaskItem(item, defaultStatus);
          if (t != null) tasks.add(t);
        }
      }
      AppLogger.i('📋 [TASKS API] Fetched ${tasks.length} task(s) for status "${status ?? 'all'}" from $endpoint');
    } catch (e) {
      AppLogger.w('⚠️ [API GET ERROR] $endpoint: $e');
    }
    return tasks;
  }

  @override
  Future<List<TaskItem>> fetchPendingTasks() async {
    try {
      final res = await _get(APIEndPoints.tasksPendingQueue);
      if (res != null) {
        final rawList = (res['results'] is List)
            ? res['results'] as List
            : (res['data'] is List
                ? res['data'] as List
                : (res['tasks'] is List ? res['tasks'] as List : []));
        if (rawList.isNotEmpty) {
          final tasks = <TaskItem>[];
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              final t = _mapJsonToTaskItem(item, TaskStatus.pending);
              if (t != null) tasks.add(t);
            }
          }
          return tasks;
        }
      }
    } catch (_) {}
    return await fetchTasks(status: 'pending');
  }

  @override
  Future<TaskItem?> fetchTaskDetails(dynamic id) async {
    final cleanId = id.toString().replaceFirst('api-task-', '').replaceFirst('task-', '');
    final endpoint = APIEndPoints.taskDetails(cleanId);
    try {
      final res = await _get(endpoint);
      if (res != null && res.isNotEmpty) {
        final Map<String, dynamic> item = res['data'] is Map<String, dynamic>
            ? res['data'] as Map<String, dynamic>
            : (res['results'] is List && (res['results'] as List).isNotEmpty
                ? (res['results'] as List).first as Map<String, dynamic>
                : res);
        final task = _mapJsonToTaskItem(item, TaskStatus.pending);
        if (task != null) {
          AppLogger.i('📋 [TASK DETAILS API] Fetched details for task #$cleanId from $endpoint');
          return task;
        }
      }
    } catch (e) {
      AppLogger.w('⚠️ [API GET ERROR] $endpoint: $e');
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffTaskSubmission(dynamic taskId) async {
    final cleanId = taskId
        .toString()
        .replaceAll('api-task-', '')
        .replaceAll('task-', '')
        .replaceAll('sub-', '');
    return await _get(APIEndPoints.staffTaskSubmission(cleanId));
  }

  @override
  Future<List<TaskItem>> getStaffTasks({required String employeeId}) async {
    final List<TaskItem> tasks = [];
    try {
      // Step 4.1: View Pending Tasks Queue (/tasks/pending/)
      final pendingTasks = await fetchPendingTasks();
      tasks.addAll(pendingTasks);

      // Step 4.4: List All Assigned Tasks (/tasks/?status=completed)
      final completedRes = await _get(APIEndPoints.completedTasks);
      if (completedRes != null && completedRes['results'] is List) {
        for (final item in completedRes['results']) {
          if (item is Map<String, dynamic>) {
            final t = _mapJsonToTaskItem(item, TaskStatus.completed);
            if (t != null) tasks.add(t);
          }
        }
      }
    } catch (_) {
      // Graceful return
    }
    return tasks;
  }

  TaskItem? _mapJsonToTaskItem(Map<String, dynamic> json, TaskStatus defaultStatus) {
    try {
      final int id = json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 1;
      final String rawName = json['name'] ?? 'Assigned Store Task';
      final String name = _toTitleCase(rawName);
      final String details = json['details'] ?? '';
      final String rawBranch = json['branch_name'] ?? json['branch_code'] ?? 'Branch ${json['branch'] ?? '1'}';
      final String branch = _toTitleCase(rawBranch);
      final String rawDept = json['department_name'] ?? 'General Store';
      final String department = _toTitleCase(rawDept);
      final String levelStr = (json['level'] ?? 'mid_level').toString().toLowerCase();
      final String executionLevel = levelStr.contains('high')
          ? 'High-Level'
          : (levelStr.contains('mid') ? 'Mid-Level' : 'Lower-Level');
      final TaskPriority priority = levelStr.contains('high')
          ? TaskPriority.high
          : (levelStr.contains('mid') ? TaskPriority.medium : TaskPriority.low);

      final targetDate = DateTime.tryParse(json['target_date'] ?? '')?.toLocal() ?? DateTime.now();
      final deadline = DateTime.tryParse(json['deadline'] ?? '')?.toLocal() ?? targetDate.add(const Duration(hours: 4));
      final createdAt = DateTime.tryParse(json['created_at'] ?? '')?.toLocal() ?? DateTime.now();

      final statusStr = (json['status'] ?? '').toString().toLowerCase();
      final TaskStatus taskStatus;
      if (statusStr == 'completed' || statusStr == 'submitted') {
        taskStatus = TaskStatus.completed;
      } else if (statusStr == 'in_progress' || statusStr == 'inprogress') {
        taskStatus = TaskStatus.inProgress;
      } else if (statusStr == 'overdue') {
        taskStatus = TaskStatus.overdue;
      } else {
        taskStatus = defaultStatus;
      }

      String assignedTo = (json['assigned_to_name'] ?? '').toString().trim();
      if (assignedTo.isEmpty && json['assignments'] is List && (json['assignments'] as List).isNotEmpty) {
        final firstAssignment = (json['assignments'] as List).first;
        if (firstAssignment is Map<String, dynamic>) {
          assignedTo = (firstAssignment['assignee_name'] ?? '').toString().trim();
        }
      }
      if (assignedTo.isEmpty) {
        assignedTo = 'Assigned Staff';
      }

      final assignedBy = json['created_by_name']?.toString() ?? 'Store Manager';
      final int? branchId = json['branch'] is int ? json['branch'] as int : int.tryParse(json['branch']?.toString() ?? '');
      final String? branchCode = json['branch_code']?.toString();
      final int? departmentId = json['department'] is int ? json['department'] as int : int.tryParse(json['department']?.toString() ?? '');
      final List<Map<String, dynamic>>? assignmentsList = (json['assignments'] is List)
          ? (json['assignments'] as List)
              .whereType<Map<String, dynamic>>()
              .toList()
          : null;

      final hour = deadline.hour % 12 == 0 ? 12 : deadline.hour % 12;
      final minute = deadline.minute.toString().padLeft(2, '0');
      final ampm = deadline.hour >= 12 ? 'PM' : 'AM';
      final timeStr = '$hour:$minute $ampm';

      return TaskItem(
        id: 'api-task-$id',
        title: name,
        time: timeStr,
        priority: priority,
        status: taskStatus,
        description: details,
        branch: branch,
        department: department,
        createdDate: createdAt,
        targetExecutionDate: targetDate,
        deadline: deadline,
        assignedTo: assignedTo,
        submitterName: assignedTo,
        executionLevel: executionLevel,
        assignedBy: assignedBy,
        category: department,
        rawId: id,
        branchId: branchId,
        branchCode: branchCode,
        departmentId: departmentId,
        assignments: assignmentsList,
      );
    } catch (_) {
      return null;
    }
  }

  static String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return '';
      return '${word[0].toUpperCase()}${word.substring(1)}';
    }).join(' ');
  }

  @override
  Future<bool> submitTask({required String taskId, required Map<String, dynamic> data}) async {
    final cleanId = taskId.replaceAll('api-task-', '').replaceAll('task-', '').replaceAll('sub-', '');

    final int skuCountChecked = data['sku_count_checked'] is int
        ? data['sku_count_checked'] as int
        : (data['sku_count'] is int
            ? data['sku_count'] as int
            : int.tryParse(data['sku_count_checked']?.toString() ?? data['sku_count']?.toString() ?? '0') ?? 0);

    final bool discrepancyFound = data['discrepancy_found'] is bool
        ? data['discrepancy_found'] as bool
        : (data['discrepancy_found']?.toString().toLowerCase() == 'true' ||
            data['discrepancy_found']?.toString().toLowerCase() == 'yes');

    final String challengesNotes = (data['challenges_notes'] ??
            data['discrepancy_details'] ??
            data['discrepancyDetails'] ??
            '')
        .toString();

    final String actionsTaken = (data['actions_taken'] ??
            data['actionsTaken'] ??
            data['details'] ??
            data['notes'] ??
            'Task completed successfully.')
        .toString();

    List<String> files = [];
    if (data['files'] is List && (data['files'] as List).isNotEmpty) {
      files = List<String>.from((data['files'] as List).map((f) => f.toString()));
    } else if (data['photos'] is List && (data['photos'] as List).isNotEmpty) {
      files = List<String>.from((data['photos'] as List).map((f) => f.toString()));
    }

    // Module A Task Submission API: POST /api/v1/staff/task-submission/{id}/
    final payload = <String, dynamic>{
      'sku_count_checked': skuCountChecked,
      'discrepancy_found': discrepancyFound,
      'challenges_notes': challengesNotes,
      'actions_taken': actionsTaken,
    };

    AppLogger.i('📤 [TASK SUBMISSION] Calling POST ${APIEndPoints.staffTaskSubmission(cleanId)}');
    final res = await _postMultipart(
      APIEndPoints.staffTaskSubmission(cleanId),
      payload,
      fileFieldName: 'files',
      filePaths: files,
    );
    if (res != null) {
      AppLogger.i('✅ [TASK SUBMISSION SUCCESS] Task #$cleanId submitted successfully: $res');
      return true;
    }

    // Standard Task Proof endpoint: POST /api/v1/tasks/{id}/submit/
    return await submitTaskProof(
      taskId: cleanId,
      details: actionsTaken,
      files: files,
    );
  }

  @override
  Future<bool> submitTaskProof({
    required String taskId,
    required String details,
    List<String> files = const [],
  }) async {
    final cleanId = taskId
        .replaceAll('api-task-', '')
        .replaceAll('task-', '')
        .replaceAll('sub-', '');
    final endpoint = APIEndPoints.submitTask(cleanId);
    final res = await _postMultipart(
      endpoint,
      {
        'details': details,
      },
      fileFieldName: 'files',
      filePaths: files,
    );
    return res != null;
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffChecklist() async {
    final res = await _get(APIEndPoints.staffChecklist);
    if (res is Map<String, dynamic>) {
      return res;
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> createTodayStaffChecklist() async {
    return await _post(APIEndPoints.staffChecklist, {});
  }

  @override
  Future<Map<String, dynamic>?> fetchChecklistTemplate() async {
    final res = await _get(APIEndPoints.checklistTemplate);
    if (res != null) {
      lastChecklistTemplate = res;
    }
    return res;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchChecklists({
    String tab = 'pending',
    String? date,
  }) async {
    final res = await _get(APIEndPoints.checklistsByTab(tab, date: date));
    if (res != null && res['results'] is List) {
      final list = List<Map<String, dynamic>>.from(res['results']);
      if (tab == 'pending') lastPendingChecklists = list;
      return list;
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> fetchChecklistDetail(dynamic id) async {
    final cleanId = id.toString().replaceAll('api-chk-', '').replaceAll('chk-', '');
    return await _get(APIEndPoints.checklistDetails(cleanId));
  }

  @override
  Future<List<Map<String, dynamic>>> fetchPendingChecklists() async {
    return await fetchChecklists(tab: 'pending');
  }

  @override
  Future<bool> submitChecklist({required String checklistId, required Map<String, dynamic> data}) async {
    final cleanId = checklistId.replaceAll('api-chk-', '').replaceAll('chk-', '');
    final res = await _post(APIEndPoints.submitChecklist(cleanId), data);
    return res != null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterTypes() async {
    final res = await _get(APIEndPoints.registerTypes);
    if (res != null && res['results'] is List) {
      lastRegisterTypes = List<Map<String, dynamic>>.from(res['results']);
      return lastRegisterTypes;
    }
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterSubmissions() async {
    final res = await _get(APIEndPoints.registerSubmissions);
    if (res != null && res['results'] is List) {
      return List<Map<String, dynamic>>.from(res['results']);
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> createRegisterSubmission({
    required Map<String, dynamic> data,
  }) async {
    return await _post(APIEndPoints.uploadRegister, data);
  }

  @override
  Future<bool> uploadRegisterImages({
    required dynamic registerSubmissionId,
    required List<String> filePaths,
  }) async {
    final res = await _postMultipart(
      APIEndPoints.uploadRegisterImages(registerSubmissionId),
      {},
      fileFieldName: 'images',
      filePaths: filePaths,
    );
    return res != null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchSectionArrangements({int branch = 1, String? date}) async {
    final endpoint = branch <= 0
        ? APIEndPoints.sectionArrangements
        : APIEndPoints.sectionArrangementsFilter(
            branch: branch,
            date: date ??
                '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
          );
    final res = await _get(endpoint);
    if (res != null && res['results'] is List) {
      lastSectionArrangements = List<Map<String, dynamic>>.from(res['results']);
      return lastSectionArrangements;
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> createSectionArrangement({
    required dynamic branchId,
    required String date,
    required List<String> departments,
    List<String> imagePaths = const [],
  }) async {
    return await _postMultipart(
      APIEndPoints.uploadSectionArrangement,
      {
        'branch': branchId.toString(),
        'date': date,
        'departments': departments,
      },
      fileFieldName: 'images',
      filePaths: imagePaths,
    );
  }

  @override
  Future<bool> uploadSectionArrangementImages({
    required dynamic arrangementId,
    required List<String> imagePaths,
  }) async {
    final res = await _postMultipart(
      APIEndPoints.uploadSectionArrangementImages(arrangementId),
      {},
      fileFieldName: 'images',
      filePaths: imagePaths,
    );
    return res != null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyBranches() async {
    final res = await _get(APIEndPoints.branches);
    if (res != null && res['results'] is List) {
      return List<Map<String, dynamic>>.from(res['results']);
    }
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyDepartments() async {
    final res = await _get(APIEndPoints.departments);
    if (res != null && res['results'] is List) {
      return List<Map<String, dynamic>>.from(res['results']);
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> fetchOwnUserRecord(int userId) async {
    return await _get(APIEndPoints.userDetail(userId));
  }

  @override
  Future<bool> requestArrearsOverride({required String arrearsId, required String reason}) async {
    final cleanId = arrearsId.replaceAll('arr-', '');
    final res = await _post(APIEndPoints.requestArrearsOverride(cleanId), {'reason': reason});
    return res != null;
  }

  @override
  Future<bool> requestPasswordReset({required String identifier}) async {
    final res = await _post(APIEndPoints.passwordReset, {'identifier': identifier});
    return res != null;
  }

  @override
  Future<List<ChecklistItem>> getChecklists({required String department}) async {
    return [];
  }

  @override
  Future<bool> submitDisplayArrangement({required Map<String, dynamic> data}) async {
    final res = await _post(APIEndPoints.uploadSectionArrangement, data);
    return res != null;
  }

  @override
  Future<bool> submitRegister({required Map<String, dynamic> data}) async {
    final res = await _post(APIEndPoints.uploadRegister, data);
    return res != null;
  }

  @override
  Future<bool> createTaskByGM({required Map<String, dynamic> data}) async {
    final res = await _post(APIEndPoints.tasks, data);
    return res != null;
  }

  @override
  Future<bool> reassignTaskByGM({required String taskId, required Map<String, dynamic> data}) async {
    final cleanId = taskId.replaceAll('api-task-', '').replaceAll('task-', '');
    final res = await _post('${APIEndPoints.tasks}$cleanId/reassign/', data);
    return res != null;
  }

  @override
  Future<bool> approveArrearsByGM({required String reportId}) async {
    final cleanId = reportId.replaceAll('arr-', '');
    final res = await _post(APIEndPoints.requestArrearsOverride(cleanId), {'action': 'approve'});
    return res != null;
  }
}
