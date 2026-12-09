import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dayfresh_app/api_endpoints/api_endpoints.dart';
import 'package:dayfresh_app/models/task_model.dart';
import 'package:dayfresh_app/models/user_model.dart';
import 'package:dayfresh_app/providers/app_state.dart';
import 'package:dayfresh_app/services/staff_api_service.dart';
import 'package:dayfresh_app/services/token_storage_service.dart';

class _MockBiometricStaffApi implements StaffApiService {
  final List<String> ops = [];
  bool serverEnabled = false;
  String? registeredDeviceId;
  String? registeredKey;

  @override
  String? accessToken;
  @override
  String? refreshToken;

  @override
  Future<Map<String, dynamic>?> fetchBiometricStatus({String? deviceId}) async {
    ops.add('status:$deviceId');
    return {
      'enabled': serverEnabled && (deviceId == null || deviceId == registeredDeviceId),
      'device_id': deviceId,
    };
  }

  @override
  Future<Map<String, dynamic>?> registerBiometric({
    required String deviceId,
    required String deviceName,
    String? biometricKey,
  }) async {
    ops.add('register:$deviceId:$deviceName');
    serverEnabled = true;
    registeredDeviceId = deviceId;
    registeredKey = biometricKey ?? 'srv-bio-key-32bytes-secret';
    return {
      'device_id': deviceId,
      'device_name': deviceName,
      'biometric_key': registeredKey,
      'enabled': true,
    };
  }

  @override
  Future<LoginResponseRecord> loginWithBiometric({
    required String deviceId,
    required String biometricKey,
  }) async {
    ops.add('login:$deviceId:$biometricKey');
    if (!serverEnabled ||
        deviceId != registeredDeviceId ||
        biometricKey != registeredKey) {
      return LoginResponseRecord(
        statusCode: 401,
        isSuccess: false,
        url: '${APIEndPoints.baseUrl}${APIEndPoints.biometricLogin}',
        requestUsername: deviceId,
        rawBody: '{"detail":"Invalid biometric credential"}',
        errorMessage: 'Invalid biometric credential',
        latency: Duration.zero,
        timestamp: DateTime.now(),
      );
    }

    accessToken = 'bio-jwt-access-token';
    refreshToken = 'bio-jwt-refresh-token';
    final user = UserModel.fromApi({
      'id': 16,
      'username': 'aslam_bio',
      'first_name': 'Aslam',
      'last_name': 'Bio',
      'role': 'staff',
      'branch_id': 2,
      'branch_name': 'Kerala Branch',
      'department_id': 3,
      'department_name': 'Store',
    });

    await TokenStorageService.instance.saveAuthSession(
      accessToken: accessToken!,
      refreshToken: refreshToken!,
      user: user,
      username: user.username,
    );

    return LoginResponseRecord(
      statusCode: 200,
      isSuccess: true,
      url: '${APIEndPoints.baseUrl}${APIEndPoints.biometricLogin}',
      requestUsername: user.username,
      rawBody: '{"access":"bio-jwt-access-token","biometric_login":true}',
      jsonBody: const {
        'access': 'bio-jwt-access-token',
        'biometric_login': true,
      },
      latency: Duration.zero,
      timestamp: DateTime.now(),
      user: user,
    );
  }

  @override
  Future<bool> disableBiometric({String? deviceId}) async {
    ops.add('disable:${deviceId ?? 'all'}');
    serverEnabled = false;
    registeredKey = null;
    return true;
  }

  @override
  Future<Map<String, dynamic>?> getStaffProfile() async {
    ops.add('me');
    return {
      'id': 16,
      'username': 'aslam_bio',
      'first_name': 'Aslam',
      'last_name': 'Bio',
      'role': 'staff',
      'branch_id': 2,
      'branch_name': 'Kerala Branch',
      'department_id': 3,
      'department_name': 'Store',
    };
  }

  @override
  void clearTokens() {
    accessToken = null;
    refreshToken = null;
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffDashboard() async => null;

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary() async => null;

  @override
  Future<Map<String, dynamic>?> fetchStaffDisplayUpdates() async => null;

  @override
  Future<Map<String, dynamic>?> fetchStaffDailyOperations() async => null;

  @override
  Future<Map<String, dynamic>?> fetchStaffArrearsReport() async => null;

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications({String? category}) async => [];

  @override
  Future<List<TaskItem>> getStaffTasks({required String employeeId}) async => [];

  @override
  Future<Map<String, dynamic>?> fetchChecklistTemplate() async => null;

  @override
  Future<List<Map<String, dynamic>>> fetchChecklists({
    String tab = 'pending',
    String? date,
  }) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterTypes() async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterSubmissions() async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchSectionArrangements({
    int branch = 1,
    String? date,
  }) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> fetchMyBranches() async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchMyDepartments() async => [];

  @override
  Future<Map<String, dynamic>?> fetchOwnUserRecord(int userId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StoreAutoPilot - Biometric Fingerprint Login API Flow Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('Biometric endpoints match Postman collection spec', () {
      expect(APIEndPoints.biometricStatus(), '/auth/biometric/status/');
      expect(
        APIEndPoints.biometricStatus(deviceId: 'mobile-device-001'),
        '/auth/biometric/status/?device_id=mobile-device-001',
      );
      expect(APIEndPoints.biometricRegister, '/auth/biometric/register/');
      expect(APIEndPoints.biometricLogin, '/auth/biometric/login/');
      expect(APIEndPoints.biometricDisable, '/auth/biometric/disable/');
    });

    test(
        'End-to-end Biometric Flow: status -> register -> logout -> biometric login -> me -> disable',
        () async {
      final mockApi = _MockBiometricStaffApi();
      final state = AppState(apiService: mockApi);

      // 02. Initially disabled
      final initialStatus = await state.loadBiometricStatus();
      expect(initialStatus, isFalse);
      expect(state.biometricEnabled, isFalse);

      // Unregistered device biometric login fails cleanly
      await expectLater(state.loginWithBiometricApi(), throwsException);

      // 03. Register biometric (Profile Toggle ON)
      final enabledOk = await state.enableBiometricWithApi();
      expect(enabledOk, isTrue);
      expect(state.biometricEnabled, isTrue);
      expect(await TokenStorageService.instance.getBiometricKey(),
          'srv-bio-key-32bytes-secret');

      // Logout clears auth session ONLY, keeps biometric_key for passwordless login
      state.logout();
      expect(state.isAuthenticated, isFalse);
      expect(await TokenStorageService.instance.getBiometricKey(),
          'srv-bio-key-32bytes-secret');
      expect(await state.loadBiometricStatus(), isTrue);

      // 04 & 05. Biometric Fingerprint Login + /auth/me/ verification
      final user = await state.loginWithBiometricApi();
      expect(state.isAuthenticated, isTrue);
      expect(user.username, 'aslam_bio');
      expect(mockApi.accessToken, 'bio-jwt-access-token');
      expect(mockApi.ops.contains('me'), isTrue);

      // 06. Disable Biometric (Profile Toggle OFF)
      final disabledOk = await state.disableBiometricWithApi();
      expect(disabledOk, isTrue);
      expect(state.biometricEnabled, isFalse);
      expect(await TokenStorageService.instance.getBiometricKey(), isNull);
    });
  });
}
