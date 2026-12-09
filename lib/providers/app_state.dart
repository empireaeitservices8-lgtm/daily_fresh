import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/dashboard_summary_model.dart';
import '../models/gm_api_models.dart';
import '../models/operations_model.dart';
import '../models/sm_hub_models.dart';
import '../models/staff_checklist_model.dart';
import '../models/staff_dashboard_model.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';
import '../repositories/gm_repository.dart';
import '../repositories/sm_repository.dart';
import '../services/app_logger.dart';
import '../services/dio_client.dart';
import '../services/offline_sync_service.dart';
import '../services/staff_api_service.dart';
import '../services/token_storage_service.dart';

class AppState extends ChangeNotifier {
  // Authentication & Profile state
  bool _isAuthenticated = false;
  UserModel _currentUser = UserModel.defaultStaff;

  // App Settings & Preferences
  bool _rememberMe = true;
  bool _biometricEnabled = false;
  bool _pushNotifications = true;
  bool _taskDeadlineAlerts = true;
  bool _checklistReminders = true;
  bool _sectionCutoffAlerts = true;

  // Services
  final OfflineSyncService offlineService = OfflineSyncService();
  late final StaffApiService apiService;
  late final GmRepository gmRepository;
  late final SmRepository smRepository;

  AppState({
    StaffApiService? apiService,
    GmRepository? gmRepository,
    SmRepository? smRepository,
  })  : apiService = apiService ?? LiveStaffApiService(),
        gmRepository = gmRepository ?? GmRepository(),
        smRepository = smRepository ?? SmRepository() {
    this.apiService.onUnauthorized = _handleSessionExpired;
    DioClient.instance.onUnauthorized = _handleSessionExpired;
  }

  // Module statuses for today
  bool _sectionArrangementSubmittedToday = false;
  bool _sectionRegistersUploadedToday = false;

  DateTime _selectedDate = DateTime.now();
  int _currentNavIndex = 0;
  int _unreadNotifications = 0;
  String _taskSearchQuery = '';
  String _submittedSearchQuery = '';
  int _submittedTabFilter = 0; // 0: All, 1: Today, 2: This Week

  List<GmBranchInfo> _branches = [];
  List<GmDepartmentInfo> _departments = [];
  bool _isLoadingBranches = false;
  String? _branchesError;
  bool _isLoadingDepartments = false;
  String? _departmentsError;

  bool get isLoadingBranches => _isLoadingBranches;
  String? get branchesError => _branchesError;
  bool get isLoadingDepartments => _isLoadingDepartments;
  String? get departmentsError => _departmentsError;

  List<GmBranchInfo> get branches => List.unmodifiable(_branches);
  List<GmDepartmentInfo> get departments => List.unmodifiable(_departments);

  // Live tasks populated from backend APIs (zero dummy data)
  final List<TaskItem> _tasks = [];

  // Getters
  bool get isAuthenticated => _isAuthenticated;
  UserModel get currentUser => _currentUser;
  DateTime get selectedDate => _selectedDate;
  int get currentNavIndex => _currentNavIndex;
  int get unreadNotifications => _unreadNotifications;
  String get taskSearchQuery => _taskSearchQuery;
  String get submittedSearchQuery => _submittedSearchQuery;
  int get submittedTabFilter => _submittedTabFilter;

  List<TaskItem> get allTasks => List.unmodifiable(_tasks);

  List<TaskItem> get pendingTasks =>
      _tasks.where((t) => t.status == TaskStatus.pending).toList();

  List<TaskItem> get inProgressTasks =>
      _tasks.where((t) => t.status == TaskStatus.inProgress).toList();

  List<TaskItem> get completedTasks => _tasks
      .where((t) =>
          t.status == TaskStatus.completed || t.status == TaskStatus.submitted)
      .toList();

  List<TaskItem> get overdueTasks =>
      _tasks.where((t) => t.status == TaskStatus.overdue).toList();

  List<TaskItem> get submittedTasks => _tasks
      .where((t) =>
          t.status == TaskStatus.submitted || t.status == TaskStatus.completed)
      .toList();

  int get totalTasksCount {
    if (_staffDashboardData != null) {
      return _staffDashboardData!.tasks.total;
    }
    if (isStoreManager && _smDashboardData != null) {
      final smModel = smSummaryModel;
      if (smModel != null && smModel.operationalTaskPipeline.total > 0) {
        return smModel.operationalTaskPipeline.total;
      }
      if (_smDashboardData!['tasks'] is Map && _smDashboardData!['tasks']['total'] is int) {
        return _smDashboardData!['tasks']['total'] as int;
      }
      if (_smDashboardData!['total_tasks'] is int) {
        return _smDashboardData!['total_tasks'] as int;
      }
    }
    if (_liveSummary?['tasks'] is Map &&
        _liveSummary!['tasks']['pending'] is int) {
      final p = _liveSummary!['tasks']['pending'] as int;
      final c = _liveSummary!['tasks']['completed'] is int
          ? _liveSummary!['tasks']['completed'] as int
          : 0;
      return p + c;
    }
    return _liveSummary?['total'] is int
        ? _liveSummary!['total'] as int
        : _tasks.length;
  }

  int get pendingTasksCount {
    if (_staffDashboardData != null) {
      return _staffDashboardData!.tasks.pending;
    }
    if (isStoreManager && _smDashboardData != null) {
      final smModel = smSummaryModel;
      if (smModel != null &&
          (_smDashboardData!.containsKey('operational_task_pipeline') ||
              _smDashboardData!.containsKey('pending_tasks'))) {
        return smModel.operationalTaskPipeline.pending;
      }
      if (_smDashboardData!['tasks'] is Map && _smDashboardData!['tasks']['pending'] is int) {
        return _smDashboardData!['tasks']['pending'] as int;
      }
    }
    if (_liveSummary?['tasks'] is Map &&
        _liveSummary!['tasks']['pending'] is int) {
      return _liveSummary!['tasks']['pending'] as int;
    }
    return _liveSummary?['pending'] is int
        ? _liveSummary!['pending'] as int
        : (_liveSummary?['pending_tasks'] is int
            ? _liveSummary!['pending_tasks'] as int
            : pendingTasks.length);
  }

  int get inProgressTasksCount => inProgressTasks.length;
  int get completedTasksCount => completedTasks.length;

  int get overdueTasksCount {
    if (isStoreManager && _smDashboardData != null) {
      final smModel = smSummaryModel;
      if (smModel != null &&
          (_smDashboardData!.containsKey('operational_task_pipeline') ||
              _smDashboardData!.containsKey('overdue_tasks'))) {
        return smModel.operationalTaskPipeline.overdue;
      }
      if (_smDashboardData!['tasks'] is Map && _smDashboardData!['tasks']['overdue'] is int) {
        return _smDashboardData!['tasks']['overdue'] as int;
      }
    }
    return _liveSummary?['overdue_tasks'] is int
        ? _liveSummary!['overdue_tasks'] as int
        : overdueTasks.length;
  }

  int get submittedTasksCount {
    if (_staffDashboardData != null) {
      return _staffDashboardData!.tasks.completed;
    }
    if (isStoreManager && _smDashboardData != null) {
      final smModel = smSummaryModel;
      if (smModel != null &&
          (_smDashboardData!.containsKey('operational_task_pipeline') ||
              _smDashboardData!.containsKey('completed_tasks'))) {
        return smModel.operationalTaskPipeline.completed;
      }
      if (_smDashboardData!['tasks'] is Map && _smDashboardData!['tasks']['completed'] is int) {
        return _smDashboardData!['tasks']['completed'] as int;
      }
    }
    if (_liveSummary?['tasks'] is Map &&
        _liveSummary!['tasks']['completed'] is int) {
      return _liveSummary!['tasks']['completed'] as int;
    }
    return _liveSummary?['submitted'] is int
        ? _liveSummary!['submitted'] as int
        : (_liveSummary?['completed'] is int
            ? _liveSummary!['completed'] as int
            : submittedTasks.length);
  }

  int get progressPercentage {
    if (_staffDashboardData != null) {
      return _staffDashboardData!.tasks.progressPercentage;
    }
    if (isStoreManager && _smDashboardData != null) {
      final smModel = smSummaryModel;
      if (smModel != null && smModel.overallOverview.complianceRate.percentage > 0) {
        return smModel.overallOverview.complianceRate.percentage.round();
      }
      if (_smDashboardData!['compliance_percentage'] is num) {
        return (_smDashboardData!['compliance_percentage'] as num).round();
      }
      if (_smDashboardData!['compliance_rate'] is num) {
        final raw = _smDashboardData!['compliance_rate'] as num;
        return (raw <= 1.0 ? raw * 100 : raw).round();
      }
    }
    if (_liveSummary?['compliance_percentage'] is num) {
      return (_liveSummary!['compliance_percentage'] as num).round();
    }
    if (totalTasksCount == 0) return 0;
    return ((submittedTasksCount / totalTasksCount) * 100).round();
  }

  // Preferences Getters
  bool get rememberMe => _rememberMe;
  bool get biometricEnabled => _biometricEnabled;
  bool get pushNotifications => _pushNotifications;
  bool get taskDeadlineAlerts => _taskDeadlineAlerts;
  bool get checklistReminders => _checklistReminders;
  bool get sectionCutoffAlerts => _sectionCutoffAlerts;

  // Module Status Getters
  bool get sectionArrangementSubmittedToday =>
      _sectionArrangementSubmittedToday;
  bool get sectionRegistersUploadedToday => _sectionRegistersUploadedToday;
  int get arrearsCount {
    if (_staffChecklistData != null) {
      return _staffChecklistData!.dailyChecklistOverview.arrears.count;
    }
    if (_staffDashboardData != null) {
      return _staffDashboardData!.dailyChecklistOverview.arrears.count;
    }
    if (_liveSummary?['daily_checklist_overview'] is Map) {
      final arr = _liveSummary!['daily_checklist_overview']['arrears'];
      if (arr is Map && arr['count'] is int) return arr['count'] as int;
    }
    return _liveSummary?['arrears'] is int
        ? _liveSummary!['arrears'] as int
        : 0;
  }

  String get complianceTier =>
      _liveSummary?['compliance_tier']?.toString() ?? 'at_risk';

  int get criticalFailures => _liveSummary?['critical_failures'] is int
      ? _liveSummary!['critical_failures'] as int
      : 0;

  int get pendingTasksQueueCount => _liveSummary?['pending_tasks'] is int
      ? _liveSummary!['pending_tasks'] as int
      : pendingTasksCount;

  int get topPerformersCount => _liveSummary?['top_performers'] is int
      ? _liveSummary!['top_performers'] as int
      : 0;

  int get atRiskStaffCount => _liveSummary?['at_risk_staff'] is int
      ? _liveSummary!['at_risk_staff'] as int
      : 0;

  int get trendShiftersCount => _liveSummary?['trend_shifters'] is int
      ? _liveSummary!['trend_shifters'] as int
      : 0;

  void setRememberMe(bool value) {
    _rememberMe = value;
    notifyListeners();
  }

  void setBiometricEnabled(bool value) {
    _biometricEnabled = value;
    notifyListeners();
  }

  bool _isUpdatingBiometric = false;
  bool get isUpdatingBiometric => _isUpdatingBiometric;

  /// Step 02: Check biometric status for current device (GET /auth/biometric/status/)
  Future<bool> loadBiometricStatus() async {
    try {
      final deviceId = await TokenStorageService.instance.getOrCreateDeviceId();
      final res = await apiService.fetchBiometricStatus(deviceId: deviceId);
      final localKey = await TokenStorageService.instance.getBiometricKey();
      if (res != null) {
        final serverEnabled = res['enabled'] == true ||
            res['is_enabled'] == true ||
            res['registered'] == true ||
            res['biometric_enabled'] == true;
        _biometricEnabled = serverEnabled && (localKey != null && localKey.isNotEmpty);
        notifyListeners();
        return _biometricEnabled;
      }
      _biometricEnabled = localKey != null &&
          localKey.isNotEmpty &&
          await TokenStorageService.instance.getBiometricEnabledFlag();
      notifyListeners();
    } catch (e) {
      AppLogger.w('⚠️ [BIOMETRIC] Status check failed: $e');
    }
    return _biometricEnabled;
  }

  /// Step 03: Enable biometric & save server biometric_key (POST /auth/biometric/register/)
  Future<bool> enableBiometricWithApi() async {
    _isUpdatingBiometric = true;
    notifyListeners();
    try {
      final deviceId = await TokenStorageService.instance.getOrCreateDeviceId();
      final deviceName = TokenStorageService.instance.getDeviceName();
      final res = await apiService.registerBiometric(
        deviceId: deviceId,
        deviceName: deviceName,
      );
      if (res != null) {
        final key = res['biometric_key']?.toString() ?? '';
        if (key.isNotEmpty) {
          await TokenStorageService.instance.saveBiometricCredential(
            deviceId: res['device_id']?.toString() ?? deviceId,
            biometricKey: key,
          );
          _biometricEnabled = true;
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      AppLogger.w('⚠️ [BIOMETRIC] Registration failed: $e');
    } finally {
      _isUpdatingBiometric = false;
      notifyListeners();
    }
    return false;
  }

  /// Step 06: Disable biometric for current device (POST /auth/biometric/disable/)
  Future<bool> disableBiometricWithApi({bool allDevices = false}) async {
    _isUpdatingBiometric = true;
    notifyListeners();
    try {
      final deviceId = allDevices
          ? null
          : await TokenStorageService.instance.getOrCreateDeviceId();
      final ok = await apiService.disableBiometric(deviceId: deviceId);
      if (ok) {
        await TokenStorageService.instance.clearBiometricCredential();
        _biometricEnabled = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      AppLogger.w('⚠️ [BIOMETRIC] Disable failed: $e');
    } finally {
      _isUpdatingBiometric = false;
      notifyListeners();
    }
    return false;
  }

  void setPushNotifications(bool value) {
    _pushNotifications = value;
    notifyListeners();
  }

  void setTaskDeadlineAlerts(bool value) {
    _taskDeadlineAlerts = value;
    notifyListeners();
  }

  void setChecklistReminders(bool value) {
    _checklistReminders = value;
    notifyListeners();
  }

  void setSectionCutoffAlerts(bool value) {
    _sectionCutoffAlerts = value;
    notifyListeners();
  }

  void markSectionArrangementSubmitted() {
    _sectionArrangementSubmittedToday = true;
    notifyListeners();
  }

  void markSectionRegistersUploaded() {
    _sectionRegistersUploadedToday = true;
    notifyListeners();
  }

  // Authentication actions
  void loginWithPhone({
    required String phone,
    String? name,
    String? role,
    String? branch,
    String? employeeId,
  }) {
    _currentUser = UserModel(
      name: name ?? _currentUser.name,
      phone: phone,
      role: role ?? _currentUser.role,
      storeBranch: branch ?? _currentUser.storeBranch,
      employeeId: employeeId ?? _currentUser.employeeId,
    );
    _isAuthenticated = true;
    _currentNavIndex = 0;
    notifyListeners();
  }

  void registerStaff({
    required String name,
    required String phone,
    required String role,
    required String storeBranch,
    String? employeeId,
  }) {
    _currentUser = UserModel(
      name: name,
      phone: phone,
      role: role,
      storeBranch: storeBranch,
      employeeId:
          employeeId ?? 'DF-${(1000 + DateTime.now().millisecond % 9000)}',
    );
    _isAuthenticated = true;
    _currentNavIndex = 0;
    notifyListeners();
  }

  void logout() {
    _isAuthenticated = false;
    _currentNavIndex = 0;
    apiService.clearTokens();
    TokenStorageService.instance.clearAuthSession(keepUsername: _rememberMe);
    AppLogger.i('🚪 User logged out. Local session cleared.');
    notifyListeners();
  }

  void _handleSessionExpired() {
    if (!_isAuthenticated) return;
    AppLogger.w(
        '⚠️ [AUTH] JWT token rejected as expired/invalid (401). Prompting fresh login without clearing saved session.');
    _isAuthenticated = false;
    _currentNavIndex = 0;
    notifyListeners();
  }

  Future<bool> checkAutoLogin() async {
    try {
      final token = await TokenStorageService.instance.getAccessToken();
      if (token == null || token.isEmpty) {
        AppLogger.i(
            'ℹ️ [AUTH] No saved session in storage. Directing to login screen.');
        return false;
      }

      // If saved JWT token has expired, do not clear storage—just prompt login for a fresh token
      if (TokenStorageService.isJwtExpired(token)) {
        AppLogger.w(
            '🔒 [AUTH] Saved JWT token has expired. Prompting login to obtain a fresh access token.');
        _isAuthenticated = false;
        notifyListeners();
        return false;
      }

      apiService.accessToken = token;
      apiService.refreshToken =
          await TokenStorageService.instance.getRefreshToken();

      final savedUser = await TokenStorageService.instance.getSavedUser();
      if (savedUser != null) {
        _currentUser = savedUser;
      }

      _isAuthenticated = true;
      _currentNavIndex = 0;
      clearDemoTasks();
      AppLogger.i(
          '🚀 [AUTH] Auto-login restored from local storage for ${_currentUser.name} (${_currentUser.role})');

      // Refresh profile from server in background if available
      final profile = await apiService.getStaffProfile();
      if (profile != null && profile.isNotEmpty) {
        final verifiedUser = UserModel.fromApi(profile);
        _currentUser = verifiedUser;
        final refresh = apiService.refreshToken ?? '';
        await TokenStorageService.instance.saveAuthSession(
          accessToken: token,
          refreshToken: refresh,
          user: verifiedUser,
          username: verifiedUser.username,
        );
      }

      if (_currentUser.isGeneralManager) {
        loadGmNotifications();
        refreshGmMonitoringBranches();
        refreshGmMonitoringDepartments();
        refreshGmDashboard();
      } else if (_currentUser.isStoreManager) {
        loadGmNotifications();
        refreshGmMonitoringBranches();
        refreshGmMonitoringDepartments();
        refreshSmDashboard();
      } else {
        loadDashboardSummary();
        loadPendingTasks();
      }

      notifyListeners();
      return true;
    } catch (e) {
      AppLogger.w('Auto-login error: $e');
    }
    return _isAuthenticated;
  }

  void bypassAuthForDemo() {
    _isAuthenticated = true;
    notifyListeners();
  }

  bool get isGeneralManager => _currentUser.isGeneralManager;
  bool get isStoreManager => _currentUser.isStoreManager;
  bool get isStaff => _currentUser.isStaff;

  final Set<String> _approvedArrears = {};
  bool isArrearsApproved(String id) => _approvedArrears.contains(id);
  void approveArrearsReport(String id) {
    _approvedArrears.add(id);
    notifyListeners();
  }

  final Set<String> _approvedTasks = {};
  final Map<String, String> _correctionRemarks = {};

  bool isTaskApproved(String id) => _approvedTasks.contains(id);
  String? getTaskCorrectionRemarks(String id) => _correctionRemarks[id];

  void approveTaskSubmission(String id) {
    _approvedTasks.add(id);
    _correctionRemarks.remove(id);
    notifyListeners();
  }

  void returnTaskSubmissionForCorrection(String id, String remarks) {
    _approvedTasks.remove(id);
    _correctionRemarks[id] = remarks;
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      _tasks[index].status = TaskStatus.pending;
      _tasks[index].actionsTaken = 'Returned by SM: $remarks';
    }
    notifyListeners();
  }

  Map<String, dynamic>? _liveSummary;
  Map<String, dynamic>? get liveSummary => _liveSummary;
  StaffDashboardModel? _staffDashboardData;
  StaffDashboardModel? get staffDashboardData => _staffDashboardData;
  StaffChecklistResponseModel? _staffChecklistData;
  StaffChecklistResponseModel? get staffChecklistData => _staffChecklistData;
  bool _isLoadingStaffChecklist = false;
  bool get isLoadingStaffChecklist => _isLoadingStaffChecklist;
  String? _staffChecklistError;
  String? get staffChecklistError => _staffChecklistError;

  Map<String, dynamic>? _staffDisplayUpdates;
  Map<String, dynamic>? get staffDisplayUpdates => _staffDisplayUpdates;
  Map<String, dynamic>? _staffDailyOperations;
  Map<String, dynamic>? get staffDailyOperations => _staffDailyOperations;
  Map<String, dynamic>? _staffArrearsReport;
  Map<String, dynamic>? get staffArrearsReport => _staffArrearsReport;
  Map<String, dynamic>? _staffChecklistTemplate;
  Map<String, dynamic>? get staffChecklistTemplate => _staffChecklistTemplate;
  List<Map<String, dynamic>> _staffChecklistsPending = [];
  List<Map<String, dynamic>> get staffChecklistsPending =>
      List.unmodifiable(_staffChecklistsPending);
  List<Map<String, dynamic>> _staffChecklistsCompleted = [];
  List<Map<String, dynamic>> get staffChecklistsCompleted =>
      List.unmodifiable(_staffChecklistsCompleted);
  List<Map<String, dynamic>> _staffChecklistsArrears = [];
  List<Map<String, dynamic>> get staffChecklistsArrears =>
      List.unmodifiable(_staffChecklistsArrears);
  List<Map<String, dynamic>> _staffRegisterTypes = [];
  List<Map<String, dynamic>> get staffRegisterTypes =>
      List.unmodifiable(_staffRegisterTypes);
  List<Map<String, dynamic>> _staffRegisterSubmissions = [];
  List<Map<String, dynamic>> get staffRegisterSubmissions =>
      List.unmodifiable(_staffRegisterSubmissions);
  List<Map<String, dynamic>> _staffSectionArrangements = [];
  List<Map<String, dynamic>> get staffSectionArrangements =>
      List.unmodifiable(_staffSectionArrangements);
  List<Map<String, dynamic>> _staffBranches = [];
  List<Map<String, dynamic>> get staffBranches =>
      List.unmodifiable(_staffBranches);
  List<Map<String, dynamic>> _staffDepartments = [];
  List<Map<String, dynamic>> get staffDepartments =>
      List.unmodifiable(_staffDepartments);

  LoginResponseRecord? get lastLoginResponse => apiService.lastLoginResponse;

  Future<LoginResponseRecord> callLoginApiOnly({
    required String username,
    required String password,
  }) async {
    return await apiService.performLoginCall(
        username: username, password: password);
  }

  Future<UserModel> proceedWithAuthenticatedUser(UserModel user) async {
    _currentUser = user;
    _isAuthenticated = true;
    _currentNavIndex = 0;
    clearDemoTasks();

    if (user.isGeneralManager) {
      _branches = [];
      _departments = [];
      _gmNotifications = [];
      _unreadNotifications = 0;
      _gmDashboardData = null;
      _gmDashboardError = null;
      loadGmNotifications();
      refreshGmMonitoringBranches();
      refreshGmMonitoringDepartments();
      refreshGmDashboard();
    } else if (user.isStoreManager) {
      _branches = [];
      _departments = [];
      _gmNotifications = [];
      _unreadNotifications = 0;
      _smDashboardData = null;
      _smDashboardError = null;
      _smStaffList = [];
      _smArrearsList = [];
      loadGmNotifications();
      refreshGmMonitoringBranches();
      refreshGmMonitoringDepartments();
      refreshSmDashboard();
    } else {
      _gmNotifications = [];
      _unreadNotifications = 0;
      _staffDashboardData = null;
      _liveSummary = null;
      _staffChecklistData = null;
      _staffDisplayUpdates = null;
      _staffDailyOperations = null;
      _staffArrearsReport = null;
      _staffChecklistTemplate = null;
      _staffChecklistsPending = [];
      _staffChecklistsCompleted = [];
      _staffChecklistsArrears = [];
      _staffRegisterTypes = [];
      _staffRegisterSubmissions = [];
      _staffSectionArrangements = [];
      loadStaffAllApis();
    }

    notifyListeners();
    return user;
  }

  Future<UserModel?> loadUserProfileFromApi() async {
    try {
      final profile = await apiService.getStaffProfile();
      if (profile != null && profile.isNotEmpty) {
        final updated = UserModel.fromApi(profile);
        _currentUser = updated;
        final refresh = apiService.refreshToken ?? '';
        await TokenStorageService.instance.saveAuthSession(
          accessToken: apiService.accessToken ?? '',
          refreshToken: refresh,
          user: updated,
          username: updated.username,
        );
        notifyListeners();
        return updated;
      }
    } catch (e) {
      AppLogger.w('Failed to load profile from /auth/me: $e');
    }
    return null;
  }

  Future<StaffChecklistResponseModel?> loadStaffChecklist(
      {bool forceRefresh = false}) async {
    if (_isLoadingStaffChecklist && !forceRefresh) return _staffChecklistData;
    _isLoadingStaffChecklist = true;
    _staffChecklistError = null;
    notifyListeners();

    try {
      final res = await apiService.fetchStaffChecklist();
      if (res != null) {
        _staffChecklistData = StaffChecklistResponseModel.fromJson(res);
        if (res['profile'] is Map<String, dynamic>) {
          final p = _staffChecklistData!.profile;
          _currentUser = _currentUser.copyWith(
            name: p.name,
            storeBranch: p.branch,
            department: p.department,
            role: p.role,
          );
        }
        AppLogger.i(
            '🏬 [APP STATE] Loaded staff checklist overview (${_staffChecklistData!.checklistItems.length} items)');
        return _staffChecklistData;
      }
    } catch (e) {
      AppLogger.w('⚠️ [APP STATE] loadStaffChecklist error: $e');
      _staffChecklistError = 'Failed to load staff checklist: $e';
    } finally {
      _isLoadingStaffChecklist = false;
      notifyListeners();
    }
    return null;
  }

  Future<Map<String, dynamic>?> loadDashboardSummary() async {
    try {
      Map<String, dynamic>? staffDash;
      Map<String, dynamic>? summary;
      try {
        staffDash = await apiService.fetchStaffDashboard();
      } catch (_) {}
      summary = await apiService.fetchDashboardSummary();

      final chosen =
          (staffDash != null && StaffDashboardModel.isStaffDashboardJson(staffDash))
              ? staffDash
              : (summary ?? staffDash);
      if (chosen != null) {
        _liveSummary = summary ?? chosen;
        if (StaffDashboardModel.isStaffDashboardJson(chosen)) {
          _staffDashboardData = StaffDashboardModel.fromJson(chosen);
          if (chosen['profile'] is Map<String, dynamic>) {
            final p = _staffDashboardData!.profile;
            _currentUser = _currentUser.copyWith(
              name: p.name,
              storeBranch: p.branch,
              department: p.department,
              role: p.role,
            );
          }
        }
        notifyListeners();
        return chosen;
      }
    } catch (e) {
      AppLogger.w(
          'Failed to load dashboard summary from /staff/dashboard/ or /dashboard/summary/: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> loadStaffDisplayUpdates() async {
    final res = await apiService.fetchStaffDisplayUpdates();
    if (res != null) {
      _staffDisplayUpdates = res;
      notifyListeners();
    }
    return res;
  }

  Future<Map<String, dynamic>?> loadStaffDailyOperations() async {
    final res = await apiService.fetchStaffDailyOperations();
    if (res != null) {
      _staffDailyOperations = res;
      notifyListeners();
    }
    return res;
  }

  Future<Map<String, dynamic>?> loadStaffArrearsReport() async {
    final res = await apiService.fetchStaffArrearsReport();
    if (res != null) {
      _staffArrearsReport = res;
      notifyListeners();
    }
    return res;
  }

  Future<void> loadStaffChecklistsAndTemplate() async {
    final results = await Future.wait([
      apiService.fetchChecklistTemplate(),
      apiService.fetchChecklists(tab: 'pending'),
      apiService.fetchChecklists(tab: 'completed'),
      apiService.fetchChecklists(tab: 'arrears'),
    ]);
    final tpl = results[0] as Map<String, dynamic>?;
    if (tpl != null) _staffChecklistTemplate = tpl;
    _staffChecklistsPending = results[1] as List<Map<String, dynamic>>;
    _staffChecklistsCompleted = results[2] as List<Map<String, dynamic>>;
    _staffChecklistsArrears = results[3] as List<Map<String, dynamic>>;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> createTodayChecklistWithApi() async {
    final created = await apiService.createTodayStaffChecklist();
    if (created != null) {
      await loadStaffChecklist(forceRefresh: true);
      await loadStaffChecklistsAndTemplate();
    }
    return created;
  }

  Future<bool> submitChecklistWithApi({
    required String checklistId,
    required Map<String, dynamic> data,
  }) async {
    final ok = await apiService.submitChecklist(
      checklistId: checklistId,
      data: data,
    );
    if (ok) {
      await Future.wait([
        loadStaffChecklist(forceRefresh: true),
        loadStaffChecklistsAndTemplate(),
        loadDashboardSummary(),
      ]);
    }
    return ok;
  }

  Future<List<Map<String, dynamic>>> loadSectionArrangementsWithApi({
    String? date,
  }) async {
    final list = await apiService.fetchSectionArrangements(
      branch: _currentUser.branchId ?? 0,
      date: date,
    );
    _staffSectionArrangements = list;
    notifyListeners();
    return list;
  }

  Future<bool> submitDisplayArrangementWithApi({
    required List<String> departments,
    List<String> imagePaths = const [],
    String? date,
  }) async {
    final targetDate = date ?? DateFormat('yyyy-MM-dd').format(_selectedDate);
    final branchId = _currentUser.branchId ?? 1;
    final res = await apiService.createSectionArrangement(
      branchId: branchId,
      date: targetDate,
      departments: departments,
      imagePaths: imagePaths,
    );
    if (res != null) {
      final arrId = res['id'];
      if (arrId != null && imagePaths.isNotEmpty) {
        await apiService.uploadSectionArrangementImages(
          arrangementId: arrId,
          imagePaths: imagePaths,
        );
      }
      _sectionArrangementSubmittedToday = true;
      await loadSectionArrangementsWithApi(date: targetDate);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> loadRegistersWithApi() async {
    final results = await Future.wait([
      apiService.fetchRegisterTypes(),
      apiService.fetchRegisterSubmissions(),
    ]);
    _staffRegisterTypes = results[0];
    _staffRegisterSubmissions = results[1];
    notifyListeners();
  }

  Future<bool> submitRegisterWithApi({
    required dynamic registerTypeId,
    required Map<String, dynamic> summaryNumbers,
    List<String> filePaths = const [],
    String? date,
  }) async {
    final targetDate = date ?? DateFormat('yyyy-MM-dd').format(_selectedDate);
    final payload = <String, dynamic>{
      'date': targetDate,
      'branch': (_currentUser.branchId ?? 1).toString(),
      'department': (_currentUser.departmentId ?? 1).toString(),
      'register_type': registerTypeId.toString(),
      'submitter': (_currentUser.id ?? 1).toString(),
      'images': <String>[],
      'summary_numbers': summaryNumbers,
    };
    final created = await apiService.createRegisterSubmission(data: payload);
    if (created != null) {
      final subId = created['id'];
      if (subId != null && filePaths.isNotEmpty) {
        await apiService.uploadRegisterImages(
          registerSubmissionId: subId,
          filePaths: filePaths,
        );
      }
      _sectionRegistersUploadedToday = true;
      await loadRegistersWithApi();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> submitTaskProofWithApi({
    required String taskId,
    required String details,
    List<String> files = const [],
  }) async {
    final ok = await apiService.submitTaskProof(
      taskId: taskId,
      details: details,
      files: files,
    );
    if (ok) {
      await Future.wait([
        loadPendingTasks(),
        loadTasksByStatus(status: 'completed'),
        loadDashboardSummary(),
      ]);
    }
    return ok;
  }

  Future<Map<String, dynamic>?> loadStaffTaskSubmissionDetail(
      dynamic taskId) async {
    return await apiService.fetchStaffTaskSubmission(taskId);
  }

  Future<void> loadStaffMasterContext() async {
    final results = await Future.wait([
      apiService.fetchMyBranches(),
      apiService.fetchMyDepartments(),
      if (_currentUser.id != null)
        apiService.fetchOwnUserRecord(_currentUser.id!)
      else
        Future<Map<String, dynamic>?>.value(null),
    ]);
    _staffBranches = results[0] as List<Map<String, dynamic>>;
    _staffDepartments = results[1] as List<Map<String, dynamic>>;
    final ownUser = results[2] as Map<String, dynamic>?;
    if (ownUser != null && ownUser.isNotEmpty) {
      _currentUser = UserModel.fromApi(ownUser);
    }
    notifyListeners();
  }

  bool _isLoadingPendingTasks = false;
  bool get isLoadingPendingTasks => _isLoadingPendingTasks;
  bool _isLoadingTasks = false;
  bool get isLoadingTasks => _isLoadingTasks;

  Future<List<TaskItem>> loadTasksByStatus(
      {String? status, String? level}) async {
    _isLoadingTasks = true;
    if (status == 'pending') {
      _isLoadingPendingTasks = true;
    }
    await Future.microtask(() {});
    notifyListeners();
    try {
      final liveTasks =
          await apiService.fetchTasks(status: status, level: level);
      if (status == null || status.isEmpty || status == 'all') {
        if (level == null || level.isEmpty || level == 'all') {
          _tasks.clear();
          _tasks.addAll(liveTasks);
        } else {
          for (final t in liveTasks) {
            final idx = _tasks.indexWhere((x) => x.id == t.id);
            if (idx != -1) {
              _tasks[idx] = t;
            } else {
              _tasks.add(t);
            }
          }
        }
      } else {
        final targetStatus = status == 'completed'
            ? TaskStatus.completed
            : (status == 'inprogress' || status == 'in_progress'
                ? TaskStatus.inProgress
                : (status == 'overdue'
                    ? TaskStatus.overdue
                    : TaskStatus.pending));

        _tasks.removeWhere((t) => t.status == targetStatus);
        if (targetStatus == TaskStatus.completed) {
          _tasks.removeWhere((t) => t.status == TaskStatus.submitted);
        }
        _tasks.insertAll(0, liveTasks);
      }
      AppLogger.i(
          '📋 Updated tasks list with ${liveTasks.length} task(s) for status "$status" (level: "$level")');
      notifyListeners();
      return liveTasks;
    } catch (e) {
      AppLogger.w('Failed to load tasks for status "$status": $e');
      return [];
    } finally {
      _isLoadingTasks = false;
      _isLoadingPendingTasks = false;
      notifyListeners();
    }
  }

  Future<List<TaskItem>> loadPendingTasks() async {
    return await loadTasksByStatus(status: 'pending');
  }

  Future<TaskItem?> fetchTaskDetails(dynamic id) async {
    try {
      final task = await apiService.fetchTaskDetails(id);
      if (task != null) {
        final index = _tasks.indexWhere((t) => t.id == task.id);
        if (index != -1) {
          _tasks[index] = task;
        } else {
          _tasks.insert(0, task);
        }
        notifyListeners();
      }
      return task;
    } catch (e) {
      AppLogger.w('Failed to fetch task details for id $id: $e');
      return null;
    }
  }

  Future<UserModel> loginWithApi({
    required String username,
    required String password,
  }) async {
    final user = await apiService.login(username: username, password: password);
    await loadUserProfileFromApi();
    await Future.wait([
      loadDashboardSummary(),
      loadPendingTasks(),
    ]);
    return await proceedWithAuthenticatedUser(user);
  }

  /// Step 04 & 05: Passwordless Biometric Login + /auth/me/ verification
  Future<UserModel> loginWithBiometricApi() async {
    final deviceId = await TokenStorageService.instance.getOrCreateDeviceId();
    final biometricKey = await TokenStorageService.instance.getBiometricKey();
    if (biometricKey == null || biometricKey.isEmpty) {
      throw Exception(
        'Biometric login is not registered on this device. Please sign in with your password and enable Biometric Login in Profile.',
      );
    }

    final rec = await apiService.loginWithBiometric(
      deviceId: deviceId,
      biometricKey: biometricKey,
    );
    if (!rec.isSuccess || rec.user == null) {
      throw Exception(
        rec.errorMessage ?? 'Biometric authentication failed on server.',
      );
    }

    _biometricEnabled = true;
    final verifiedUser = await loadUserProfileFromApi() ?? rec.user!;
    return await proceedWithAuthenticatedUser(verifiedUser);
  }

  Future<void> loadStaffAllApis() async {
    try {
      // Folder 02: Staff Dashboard & Operations
      await loadDashboardSummary();
      await loadStaffChecklist();
      await Future.wait([
        loadStaffDisplayUpdates(),
        loadStaffDailyOperations(),
        loadStaffArrearsReport(),
      ]);

      // Folder 06: Notifications & Master Context
      final notifs = await apiService.fetchNotifications();
      _gmNotifications = notifs;
      _unreadNotifications = notifs.where((n) => n['is_read'] != true).length;
      await loadStaffMasterContext();

      // Folder 03: Assigned Tasks (Pending & Completed)
      final liveTasks =
          await apiService.getStaffTasks(employeeId: _currentUser.employeeId);
      if (liveTasks.isNotEmpty) {
        for (final lt in liveTasks) {
          final idx = _tasks.indexWhere((t) => t.id == lt.id);
          if (idx != -1) {
            _tasks[idx] = lt;
          } else {
            _tasks.insert(0, lt);
          }
        }
      }

      // Folder 04: Daily SOP Checklists & Templates
      await loadStaffChecklistsAndTemplate();

      // Folder 05: Section Arrangements & Registers
      await loadRegistersWithApi();
      await loadSectionArrangementsWithApi();
      notifyListeners();
    } catch (e) {
      AppLogger.w('⚠️ [STAFF INIT] Error loading staff APIs: $e');
    }
  }

  bool loginWithCredentials(
      {required String username, required String password}) {
    final u = username.trim().toLowerCase();
    if (u == 'gm' ||
        u == 'admin' ||
        u.contains('general') ||
        u.startsWith('gm') ||
        u.contains('gm@')) {
      _currentUser = UserModel.defaultGM;
      clearDemoTasks();
      _branches = [];
      _departments = [];
      _gmDashboardData = null;
    } else if (u == 'sm' ||
        u == 'dm' ||
        u == 'storemanager' ||
        u.contains('store') ||
        u.startsWith('sm') ||
        u.startsWith('dm') ||
        u.contains('sm@') ||
        u.contains('dm@')) {
      _currentUser = UserModel.defaultSM;
      clearDemoTasks();
      _branches = [];
      _departments = [];
      _smDashboardData = null;
    } else {
      _currentUser = UserModel.defaultStaff;
    }
    _isAuthenticated = true;
    _currentNavIndex = 0;
    notifyListeners();
    return true;
  }

  void switchUserRole(UserRole role) {
    if (role == UserRole.generalManager) {
      _currentUser = UserModel.defaultGM;
      clearDemoTasks();
      _branches = [];
      _departments = [];
      _gmDashboardData = null;
    } else if (role == UserRole.storeManager) {
      _currentUser = UserModel.defaultSM;
      clearDemoTasks();
      _branches = [];
      _departments = [];
      _smDashboardData = null;
    } else {
      _currentUser = UserModel.defaultStaff;
    }
    notifyListeners();
  }

  TaskItem createTaskByGM({
    required String branch,
    required String title,
    required String details,
    required DateTime targetExecutionDate,
    required DateTime deadline,
    required String department,
    required String executionLevel,
    required String assignedTo,
    TaskPriority priority = TaskPriority.high,
    int? branchId,
    int? departmentId,
  }) {
    final newTask = TaskItem(
      id: 'task-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      time:
          '${targetExecutionDate.hour.toString().padLeft(2, '0')}:${targetExecutionDate.minute.toString().padLeft(2, '0')} AM',
      priority: priority,
      status: TaskStatus.pending,
      description: details,
      branch: branch,
      branchLocation: branch,
      branchId: branchId,
      department: department,
      departmentId: departmentId,
      createdDate: DateTime.now(),
      targetExecutionDate: targetExecutionDate,
      deadline: deadline,
      assignedTo: assignedTo,
      submitterName: assignedTo,
      executionLevel: executionLevel,
      assignedBy:
          '${_currentUser.name} (${_currentUser.isStoreManager ? 'SM' : 'GM'})',
      category: department,
      syncStatus: SyncStatus.pendingSync,
    );
    _tasks.insert(0, newTask);
    _unreadNotifications++;
    notifyListeners();
    return newTask;
  }

  int resolveBranchId(String? branchName, {int? defaultId}) {
    if (defaultId != null && defaultId > 0) return defaultId;
    if (branchName == null || branchName.isEmpty) {
      return _currentUser.branchId ?? 1;
    }
    final lower = branchName.toLowerCase().trim();
    for (final mb in _masterBranches) {
      final name = mb['name']?.toString().toLowerCase().trim() ?? '';
      final code = mb['code']?.toString().toLowerCase().trim() ?? '';
      final id = mb['id'] is int
          ? mb['id'] as int
          : int.tryParse(mb['id']?.toString() ?? '');
      if (id != null &&
          id > 0 &&
          (name == lower || code == lower || lower.contains(name))) {
        return id;
      }
    }
    for (final b in _branches) {
      if (b.name.toLowerCase().trim() == lower ||
          (b.branchCode != null &&
              b.branchCode!.toLowerCase().trim() == lower) ||
          b.id.toLowerCase().trim() == lower ||
          b.location.toLowerCase().trim() == lower) {
        if (b.numericId > 0) return b.numericId;
        final parsed = int.tryParse(b.id.replaceAll('br-', ''));
        if (parsed != null && parsed > 0) return parsed;
      }
    }
    return _currentUser.branchId ?? 1;
  }

  int resolveDepartmentId(String? deptName, {int? defaultId}) {
    if (defaultId != null && defaultId > 0) return defaultId;
    if (deptName == null || deptName.isEmpty) {
      return _currentUser.departmentId ?? 1;
    }
    final lower = deptName.toLowerCase().trim();
    for (final md in _masterDepartments) {
      final name = md['name']?.toString().toLowerCase().trim() ?? '';
      final id = md['id'] is int
          ? md['id'] as int
          : int.tryParse(md['id']?.toString() ?? '');
      if (id != null && id > 0 && (name == lower || lower.contains(name))) {
        return id;
      }
    }
    for (final d in _departments) {
      if (d.name.toLowerCase().trim() == lower ||
          d.id.toLowerCase().trim() == lower) {
        final parsed = int.tryParse(d.id.replaceAll('dept-', ''));
        if (parsed != null && parsed > 0) return parsed;
      }
    }
    return _currentUser.departmentId ?? 1;
  }

  // GM State Management (Dio Integration)
  bool _isLoadingGmDashboard = false;
  String? _gmDashboardError;
  Map<String, dynamic>? _gmDashboardData;
  Map<String, dynamic>? _gmOperationsHub;
  List<GmAssignableUser> _assignableUsers = [];
  List<GmUserRecord> _gmUsers = [];
  List<Map<String, dynamic>> _masterBranches = [];
  List<Map<String, dynamic>> _masterDepartments = [];
  List<Map<String, dynamic>> _gmNotifications = [];
  final Map<String, List<Map<String, dynamic>>> _notificationsByCategory = {};
  final Set<String> _loadingNotificationCategories = {};
  bool _isLoadingNotifications = false;
  List<GmExportJob> _gmExportJobs = [];
  Map<String, dynamic>? _gmComplianceMatrix;
  List<Map<String, dynamic>> _gmTaskAnalytics = [];
  List<Map<String, dynamic>> _gmChecklistAnalytics = [];
  bool _isLoadingGmAnalytics = false;
  String _gmLevelFilter = 'All';

  bool get isLoadingGmDashboard => _isLoadingGmDashboard;
  String? get gmDashboardError => _gmDashboardError;
  Map<String, dynamic>? get gmDashboardData => _gmDashboardData;
  Map<String, dynamic>? get gmOperationsHub => _gmOperationsHub;
  List<GmAssignableUser> get assignableUsers => _assignableUsers;
  List<GmUserRecord> get gmUsers => _gmUsers;
  List<Map<String, dynamic>> get masterBranches => _masterBranches;
  List<Map<String, dynamic>> get masterDepartments => _masterDepartments;
  List<Map<String, dynamic>> get gmNotifications => _gmNotifications;
  List<Map<String, dynamic>> notificationsForCategory(String category) {
    final key = category.trim().toLowerCase();
    if (key.isEmpty || key == 'all') {
      return _notificationsByCategory['all'] ?? _gmNotifications;
    }
    return _notificationsByCategory[key] ?? const [];
  }
  bool get isLoadingNotifications => _isLoadingNotifications;
  bool isLoadingNotificationCategory(String category) {
    final key = category.trim().toLowerCase();
    return _loadingNotificationCategories.contains(key.isEmpty ? 'all' : key);
  }
  List<GmExportJob> get gmExportJobs => _gmExportJobs;
  Map<String, dynamic>? get gmComplianceMatrix => _gmComplianceMatrix;
  List<Map<String, dynamic>> get gmTaskAnalytics => _gmTaskAnalytics;
  List<Map<String, dynamic>> get gmChecklistAnalytics => _gmChecklistAnalytics;
  bool get isLoadingGmAnalytics => _isLoadingGmAnalytics;
  DashboardSummaryModel? get gmSummaryModel => _gmDashboardData != null
      ? DashboardSummaryModel.fromJson(_gmDashboardData!)
      : null;
  DashboardSummaryModel? get smSummaryModel => _smDashboardData != null
      ? DashboardSummaryModel.fromJson(_smDashboardData!)
      : null;
  DashboardSummaryModel? get staffSummaryModel => _liveSummary != null
      ? DashboardSummaryModel.fromJson(_liveSummary!)
      : null;
  String get gmLevelFilter => _gmLevelFilter;

  void setGmLevelFilter(String level) {
    _gmLevelFilter = level;
    notifyListeners();
  }

  Future<void> refreshGmDashboard({
    bool forceRefresh = false,
    dynamic branch,
    dynamic department,
    String? date,
  }) async {
    clearDemoTasks();
    _isLoadingGmDashboard = true;
    _gmDashboardError = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        gmRepository.fetchDashboardSummary(
          branch: branch,
          department: department,
          date: date,
        ),
        gmRepository.fetchTasks(
          level: _gmLevelFilter == 'All' ? null : _gmLevelFilter,
        ),
      ]);

      final summary = results[0] as Map<String, dynamic>?;
      final apiTasks = results[1] as List<TaskItem>;

      if (summary != null) {
        _gmDashboardData = summary;
      } else {
        _gmDashboardData = null;
        _gmDashboardError = 'Failed to load executive metrics from API.';
      }

      if (_gmLevelFilter == 'All') {
        _tasks
          ..clear()
          ..addAll(apiTasks);
      } else {
        for (final newTask in apiTasks) {
          final existingIdx = _tasks.indexWhere(
            (t) =>
                (newTask.rawId != null && t.rawId == newTask.rawId) ||
                t.id == newTask.id,
          );
          if (existingIdx != -1) {
            _tasks[existingIdx] = newTask;
          } else {
            _tasks.insert(0, newTask);
          }
        }
      }

      // Sync master data cleanly in background from API
      gmRepository.fetchMasterBranches().then((list) {
        _masterBranches = list;
        if (_branches.isEmpty && list.isNotEmpty) {
          _branches = list.map(GmBranchInfo.fromApiJson).toList();
        }
        notifyListeners();
      });
      gmRepository.fetchMasterDepartments().then((list) {
        _masterDepartments = list;
        if (_departments.isEmpty && list.isNotEmpty) {
          _departments = list.map(GmDepartmentInfo.fromApiJson).toList();
        }
        notifyListeners();
      });
    } catch (e) {
      AppLogger.w('⚠️ [GM DASHBOARD] Failed to refresh: $e');
      _gmDashboardData = null;
      _gmDashboardError =
          'Failed to load executive metrics. Please check network.';
    } finally {
      _isLoadingGmDashboard = false;
      notifyListeners();
    }
  }

  Future<void> loadGmAnalytics() async {
    _isLoadingGmAnalytics = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        gmRepository.fetchComplianceMatrix(),
        gmRepository.fetchTaskAnalyticsReports(),
        gmRepository.fetchChecklistAnalytics(),
        gmRepository.fetchExportJobs(),
      ]);
      _gmComplianceMatrix = results[0] as Map<String, dynamic>?;
      _gmTaskAnalytics = results[1] as List<Map<String, dynamic>>;
      _gmChecklistAnalytics = results[2] as List<Map<String, dynamic>>;
      _gmExportJobs = results[3] as List<GmExportJob>;
    } catch (e) {
      AppLogger.w('⚠️ [GM ANALYTICS] Failed to load analytics from API: $e');
    } finally {
      _isLoadingGmAnalytics = false;
      notifyListeners();
    }
  }

  Future<void> refreshGmOperationsHub() async {
    try {
      final hub = await gmRepository.fetchOperationsHub();
      if (hub != null) {
        _gmOperationsHub = hub;
        notifyListeners();
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM HUB] Error loading operations hub: $e');
    }
  }

  Future<List<GmAssignableUser>> loadGmAssignableUsers({
    dynamic branch,
    dynamic department,
    String? level,
  }) async {
    final users = await gmRepository.fetchAssignableUsers(
      branch: branch,
      department: department,
      level: level,
    );
    _assignableUsers = users;
    notifyListeners();
    return users;
  }

  Future<List<GmUserRecord>> loadGmUsers({int? page}) async {
    final users = await gmRepository.fetchUsers(page: page);
    _gmUsers = users;
    notifyListeners();
    return users;
  }

  Future<void> loadGmNotifications({String? category}) async {
    final cleanCat = category?.trim().toLowerCase();
    final cacheKey =
        (cleanCat == null || cleanCat.isEmpty) ? 'all' : cleanCat;
    _isLoadingNotifications = true;
    _loadingNotificationCategories.add(cacheKey);
    notifyListeners();
    try {
      final queryCat = cacheKey == 'all' ? null : cacheKey;
      final list = (_currentUser.isStaff && _isAuthenticated)
          ? await apiService.fetchNotifications(category: queryCat)
          : await gmRepository.fetchNotifications(category: queryCat);
      if (queryCat == null) {
        _gmNotifications = list;
        _notificationsByCategory['all'] = list;
        _unreadNotifications = list.where((n) => n['is_read'] != true).length;
      } else {
        _notificationsByCategory[queryCat] = list;
      }
    } catch (e) {
      AppLogger.w('⚠️ [NOTIFICATIONS] Error loading notifications: $e');
    } finally {
      _loadingNotificationCategories.remove(cacheKey);
      _isLoadingNotifications = _loadingNotificationCategories.isNotEmpty;
      notifyListeners();
    }
  }

  Future<bool> markNotificationReadWithApi(dynamic id) async {
    final ok = (_currentUser.isStaff && _isAuthenticated)
        ? await apiService.markNotificationAsRead(id.toString())
        : await gmRepository.markNotificationRead(id);
    if (ok) {
      for (final n in _gmNotifications) {
        if (n['id']?.toString() == id.toString()) {
          n['is_read'] = true;
        }
      }
      for (final catList in _notificationsByCategory.values) {
        for (final n in catList) {
          if (n['id']?.toString() == id.toString()) {
            n['is_read'] = true;
          }
        }
      }
      _unreadNotifications =
          _gmNotifications.where((n) => n['is_read'] != true).length;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> markAllNotificationsReadWithApi() async {
    final ok = (_currentUser.isStaff && _isAuthenticated)
        ? await apiService.markAllNotificationsRead()
        : await gmRepository.markAllNotificationsRead();
    _unreadNotifications = 0;
    for (final n in _gmNotifications) {
      n['is_read'] = true;
    }
    for (final catList in _notificationsByCategory.values) {
      for (final n in catList) {
        n['is_read'] = true;
      }
    }
    notifyListeners();
    return ok;
  }

  Future<bool> changePasswordWithApi({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (_currentUser.isStaff && _isAuthenticated) {
      return await apiService.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
    }
    return await gmRepository.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
  }

  Future<void> refreshGmMonitoringBranches() async {
    _isLoadingBranches = true;
    _branchesError = null;
    notifyListeners();
    try {
      final list = await gmRepository.fetchBranches();
      _branches = list;
    } catch (e) {
      AppLogger.w('⚠️ [GM MONITORING] Error fetching branches: $e');
      _branches = [];
      _branchesError = 'Failed to load branches from API.';
    } finally {
      _isLoadingBranches = false;
      notifyListeners();
    }
  }

  Future<void> refreshGmMonitoringDepartments() async {
    _isLoadingDepartments = true;
    _departmentsError = null;
    notifyListeners();
    try {
      final list = await gmRepository.fetchDepartments();
      _departments = list;
    } catch (e) {
      AppLogger.w('⚠️ [GM MONITORING] Error fetching departments: $e');
      _departments = [];
      _departmentsError = 'Failed to load department SOP metrics.';
    } finally {
      _isLoadingDepartments = false;
      notifyListeners();
    }
  }

  Future<List<GmDailyReportSubmissionItem>> loadGmDailyReports({
    int? branch,
    String? status,
  }) async {
    return await gmRepository.fetchDailyReports(branch: branch, status: status);
  }

  Future<List<GmSectionDisplayItem>> loadGmSectionArrangements({
    int? branch,
    String? status,
  }) async {
    return await gmRepository.fetchSectionArrangements(
      branch: branch,
      status: status,
    );
  }

  Future<List<GmRegisterSubmissionItem>> loadGmSectionRegisters({
    int? branch,
    dynamic registerType,
  }) async {
    return await gmRepository.fetchSectionRegisters(
      branch: branch,
      registerType: registerType,
    );
  }

  Future<bool> createGmTaskWithApi({
    required String title,
    required String details,
    required String branch,
    required String department,
    required String executionLevel,
    required String assignedTo,
    required DateTime targetExecutionDate,
    required DateTime deadline,
    int? branchId,
    int? departmentId,
    int? assigneeId,
    TaskPriority priority = TaskPriority.high,
  }) async {
    final bool isAllBranches = branch.toLowerCase().contains('all branch');
    final bool isAllDepts = department.toLowerCase().contains('all department');
    final int resolvedBranchId = resolveBranchId(branch, defaultId: branchId);
    final int resolvedDepartmentId =
        resolveDepartmentId(department, defaultId: departmentId);

    // Transmit via Dio client matching POST /api/v1/tasks/ payload
    try {
      final String levelKey = executionLevel.toLowerCase().contains('lower') ||
              executionLevel.toLowerCase().contains('low')
          ? 'lower_level'
          : 'mid_level';

      final payload = <String, dynamic>{
        'branch': isAllBranches ? 'all' : resolvedBranchId,
        'department': isAllDepts ? 'all' : resolvedDepartmentId,
        'name': title,
        'details': details,
        'target_date': DateFormat('yyyy-MM-dd').format(targetExecutionDate),
        'deadline': deadline.toUtc().toIso8601String(),
        'level': levelKey,
        if (assigneeId != null &&
            assigneeId > 0 &&
            !isAllBranches &&
            !isAllDepts)
          'assigned_to': assigneeId,
      };

      final response = await gmRepository.createTask(payload);

      final createdTasks = <TaskItem>[];
      if (response.containsKey('id')) {
        final serverTask =
            TaskItem.fromApiJson(response, defaultStatus: TaskStatus.pending);
        createdTasks.add(
          serverTask.copyWith(
            assignedTo:
                assignedTo.isNotEmpty ? assignedTo : serverTask.assignedTo,
            submitterName:
                assignedTo.isNotEmpty ? assignedTo : serverTask.submitterName,
            assignedBy: '${_currentUser.name} (HQ)',
          ),
        );
      } else if (response['tasks'] is List &&
          (response['tasks'] as List).isNotEmpty) {
        for (final item in response['tasks'] as List) {
          if (item is Map<String, dynamic>) {
            createdTasks.add(
              TaskItem.fromApiJson(item, defaultStatus: TaskStatus.pending),
            );
          }
        }
      }

      await refreshGmDashboard();
      for (final ct in createdTasks.reversed) {
        if (!_tasks.any((t) => t.id == ct.id || (ct.rawId != null && t.rawId == ct.rawId))) {
          _tasks.insert(0, ct);
        }
      }
      notifyListeners();
      return true;
    } catch (e) {
      AppLogger.w('⚠️ [GM CREATE TASK] API submission failed: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateGmTaskWithApi({
    required String taskId,
    String? title,
    String? details,
    DateTime? deadline,
  }) async {
    final cleanId = taskId.replaceAll('api-task-', '').replaceAll('task-', '');
    final patchData = <String, dynamic>{
      if (title != null && title.isNotEmpty) 'name': title,
      if (details != null) 'details': details,
      if (deadline != null) 'deadline': deadline.toUtc().toIso8601String(),
    };
    final updated = isStoreManager
        ? await smRepository.updateTask(cleanId, patchData)
        : await gmRepository.updateTask(cleanId, patchData);
    final idx = _tasks
        .indexWhere((t) => t.id == taskId || t.rawId?.toString() == cleanId);
    if (idx != -1 && updated != null) {
      _tasks[idx] = updated;
      notifyListeners();
    }
    return updated != null;
  }

  Future<bool> closeGmTaskWithApi({
    required String taskId,
    required String closureNote,
  }) async {
    final cleanId = taskId.replaceAll('api-task-', '').replaceAll('task-', '');
    final closedTask = isStoreManager
        ? await smRepository.closeTask(taskId: cleanId, closureNote: closureNote)
        : await gmRepository.closeTask(
            taskId: cleanId,
            closureNote: closureNote,
          );
    final idx = _tasks
        .indexWhere((t) => t.id == taskId || t.rawId?.toString() == cleanId);
    if (idx != -1 && closedTask != null) {
      _tasks[idx] = closedTask;
      notifyListeners();
    }
    return closedTask != null;
  }

  Future<bool> acknowledgeTaskWithApi({
    required String taskId,
    required int assignedToUserId,
    String? assignedToName,
  }) async {
    final cleanId = taskId.replaceAll('api-task-', '').replaceAll('task-', '');
    final ok = isStoreManager
        ? await smRepository.acknowledgeTask(
            taskId: cleanId,
            assignedTo: assignedToUserId,
          )
        : await gmRepository.acknowledgeTask(
            taskId: cleanId,
            assignedTo: assignedToUserId,
          );
    final idx = _tasks
        .indexWhere((t) => t.id == taskId || t.rawId?.toString() == cleanId);
    if (idx != -1 && ok) {
      _tasks[idx] = _tasks[idx].copyWith(
        dmAcknowledged: true,
        assignedToId: assignedToUserId,
        assignedTo: assignedToName ?? _tasks[idx].assignedTo,
      );
      notifyListeners();
    }
    return ok;
  }

  Future<List<GmExportJob>> loadGmExportJobs() async {
    final jobs = await gmRepository.fetchExportJobs();
    _gmExportJobs = jobs;
    notifyListeners();
    return jobs;
  }

  Future<GmExportJob?> createGmExportJob({
    String format = 'xlsx',
    List<String> reports = const ['checklist', 'task', 'sop_compliance'],
    dynamic branchId,
    String? dateFrom,
    String? dateTo,
  }) async {
    final now = DateTime.now();
    final fmt = DateFormat('yyyy-MM-dd');
    final job = await gmRepository.createExportJob({
      'format': format,
      'reports': reports,
      'filters': {
        if (branchId != null) 'branch': branchId,
      },
      'date_from':
          dateFrom ?? fmt.format(now.subtract(const Duration(days: 7))),
      'date_to': dateTo ?? fmt.format(now),
    });
    if (job != null) {
      _gmExportJobs.insert(0, job);
      notifyListeners();
    }
    return job;
  }

  // Store Manager (SM) State Management (Dio Integration)
  bool _isLoadingSmDashboard = false;
  String? _smDashboardError;
  Map<String, dynamic>? _smDashboardData;
  List<Map<String, dynamic>> _smStaffList = [];
  List<Map<String, dynamic>> _smArrearsList = [];

  SmEodReportsResponse? _smEodReportsData;
  bool _isLoadingSmEodReports = false;
  String? _smEodReportsError;

  SmAuditReviewResponse? _smAuditReviewData;
  bool _isLoadingSmAuditReview = false;
  String? _smAuditReviewError;

  bool get isLoadingSmDashboard => _isLoadingSmDashboard;
  String? get smDashboardError => _smDashboardError;
  Map<String, dynamic>? get smDashboardData => _smDashboardData;
  List<Map<String, dynamic>> get smStaffList => _smStaffList;
  List<Map<String, dynamic>> get smArrearsList => _smArrearsList;

  SmEodReportsResponse? get smEodReportsData => _smEodReportsData;
  bool get isLoadingSmEodReports => _isLoadingSmEodReports;
  String? get smEodReportsError => _smEodReportsError;

  SmAuditReviewResponse? get smAuditReviewData => _smAuditReviewData;
  bool get isLoadingSmAuditReview => _isLoadingSmAuditReview;
  String? get smAuditReviewError => _smAuditReviewError;

  Future<void> refreshSmDashboard({bool forceRefresh = false}) async {
    clearDemoTasks();
    _isLoadingSmDashboard = true;
    _smDashboardError = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        smRepository.fetchDashboardSummary(),
        smRepository.fetchBranchStaff(
          branchId: _currentUser.branchId,
          departmentId: _currentUser.departmentId,
        ),
        smRepository.fetchArrearsList(),
        smRepository.fetchBranchTasks(),
      ]);

      final summary = results[0] as Map<String, dynamic>?;
      final staff = results[1] as List<Map<String, dynamic>>;
      final arrears = results[2] as List<Map<String, dynamic>>;
      final branchTasks = results[3] as List<TaskItem>;

      if (summary != null) {
        _smDashboardData = summary;
      } else {
        _smDashboardData = null;
        _smDashboardError = 'Failed to sync store metrics from API.';
      }
      _smStaffList = staff;
      _smArrearsList = arrears;
      _tasks
        ..clear()
        ..addAll(branchTasks);

      if (forceRefresh) {
        await Future.wait([
          refreshSmEodReports(forceRefresh: true),
          refreshSmAuditReview(forceRefresh: true),
          loadGmNotifications(),
        ]);
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM/SM DASHBOARD] Sync error: $e');
      _smDashboardData = null;
      _smDashboardError =
          'Failed to sync store/department metrics. Please check network.';
    } finally {
      _isLoadingSmDashboard = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> createDmStaffUserWithApi(
      Map<String, dynamic> userData) async {
    final created = await smRepository.createStaffUser(userData);
    if (created != null) {
      final updatedStaff = await smRepository.fetchBranchStaff(
        branchId: _currentUser.branchId,
        departmentId: _currentUser.departmentId,
      );
      _smStaffList = updatedStaff;
      notifyListeners();
    }
    return created;
  }

  Future<SmEodReportsResponse?> refreshSmEodReports(
      {bool forceRefresh = false}) async {
    if (_isLoadingSmEodReports && !forceRefresh) return _smEodReportsData;
    _isLoadingSmEodReports = true;
    _smEodReportsError = null;
    notifyListeners();

    try {
      final response = await smRepository.fetchEodReports();
      _smEodReportsData = response;
      AppLogger.i(
          '🏬 [APP STATE] Updated SM EOD reports (${response.reports.length} items)');
      return response;
    } catch (e) {
      AppLogger.w('⚠️ [APP STATE] refreshSmEodReports error: $e');
      _smEodReportsError = 'Failed to load EOD reports: $e';
      return null;
    } finally {
      _isLoadingSmEodReports = false;
      notifyListeners();
    }
  }

  Future<SmAuditReviewResponse?> refreshSmAuditReview(
      {bool forceRefresh = false}) async {
    if (_isLoadingSmAuditReview && !forceRefresh) return _smAuditReviewData;
    _isLoadingSmAuditReview = true;
    _smAuditReviewError = null;
    notifyListeners();

    try {
      final response = await smRepository.fetchAuditReview();
      _smAuditReviewData = response;
      AppLogger.i(
          '🏬 [APP STATE] Updated SM Audit Review (${response.auditLogs.length} logs, ${response.arrears.length} arrears)');
      return response;
    } catch (e) {
      AppLogger.w('⚠️ [APP STATE] refreshSmAuditReview error: $e');
      _smAuditReviewError = 'Failed to load Audit & Review: $e';
      return null;
    } finally {
      _isLoadingSmAuditReview = false;
      notifyListeners();
    }
  }

  Future<bool> delegateTaskBySmWithApi({
    required String title,
    required String details,
    required String branch,
    required String department,
    required String executionLevel,
    required String assignedTo,
    required DateTime targetExecutionDate,
    required DateTime deadline,
    int? branchId,
    int? departmentId,
    int? assigneeId,
    TaskPriority priority = TaskPriority.high,
  }) async {
    final bool isAllBranches = branch.toLowerCase().contains('all branch');
    final int resolvedBranchId = resolveBranchId(branch, defaultId: branchId);
    // Per DM flow spec: department cannot be 'all'; locked to DM's own department
    final int resolvedDepartmentId = _currentUser.departmentId ??
        resolveDepartmentId(department, defaultId: departmentId);

    try {
      final String levelKey = executionLevel.toLowerCase().contains('lower') ||
              executionLevel.toLowerCase().contains('low')
          ? 'lower_level'
          : 'mid_level';

      final payload = <String, dynamic>{
        'branch': isAllBranches ? 'all' : resolvedBranchId,
        'department': resolvedDepartmentId,
        'name': title,
        'details': details,
        'target_date': DateFormat('yyyy-MM-dd').format(targetExecutionDate),
        'deadline': deadline.toUtc().toIso8601String(),
        'level': levelKey,
        if (assigneeId != null && assigneeId > 0 && !isAllBranches)
          'assigned_to': assigneeId,
      };

      final response = await smRepository.delegateTask(payload);

      final createdTasks = <TaskItem>[];
      if (response.containsKey('id')) {
        final serverTask =
            TaskItem.fromApiJson(response, defaultStatus: TaskStatus.pending);
        createdTasks.add(
          serverTask.copyWith(
            assignedTo:
                assignedTo.isNotEmpty ? assignedTo : serverTask.assignedTo,
            submitterName:
                assignedTo.isNotEmpty ? assignedTo : serverTask.submitterName,
            assignedBy: '${_currentUser.name} (DM)',
          ),
        );
      } else if (response['tasks'] is List &&
          (response['tasks'] as List).isNotEmpty) {
        for (final item in response['tasks'] as List) {
          if (item is Map<String, dynamic>) {
            createdTasks.add(
              TaskItem.fromApiJson(item, defaultStatus: TaskStatus.pending),
            );
          }
        }
      }

      await refreshSmDashboard();
      for (final ct in createdTasks.reversed) {
        if (!_tasks.any((t) => t.id == ct.id || (ct.rawId != null && t.rawId == ct.rawId))) {
          _tasks.insert(0, ct);
        }
      }
      notifyListeners();
      return true;
    } catch (e) {
      AppLogger.w('⚠️ [DM DELEGATE TASK] API error: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> requestArrearsOverrideWithApi({
    required String arrearsId,
    required String reason,
  }) async {
    try {
      final success = await smRepository.requestArrearsOverride(
        arrearsId: arrearsId,
        reason: reason,
      );
      if (success) {
        final idx = _smArrearsList.indexWhere((a) => a['id'] == arrearsId);
        if (idx != -1) {
          _smArrearsList[idx]['arrears_status'] = 'override_requested';
          notifyListeners();
        }
      }
      return success;
    } catch (e) {
      AppLogger.w('⚠️ [SM ARREARS OVERRIDE] Request error: $e');
      return false;
    }
  }

  void reassignTask({
    required String taskId,
    required String newAssignee,
    required String newExecutionLevel,
    String? note,
  }) {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index != -1) {
      final old = _tasks[index];
      _tasks[index] = old.copyWith(
        assignedTo: newAssignee,
        submitterName: newAssignee,
        executionLevel: newExecutionLevel,
        actionsTaken: note != null && note.isNotEmpty
            ? 'Reassigned: $note'
            : old.actionsTaken,
      );
      _unreadNotifications++;
      notifyListeners();
    }
  }

  void updateTaskStatus(String taskId, TaskStatus newStatus) {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index != -1) {
      _tasks[index].status = newStatus;
      if (newStatus == TaskStatus.completed ||
          newStatus == TaskStatus.submitted) {
        _tasks[index].submittedAt = DateTime.now();
      }
      notifyListeners();
    }
  }

  void updateCurrentUser(UserModel user) {
    _currentUser = user;
    notifyListeners();
  }

  // Setters & Actions
  void setNavIndex(int index) {
    _currentNavIndex = index;
    notifyListeners();
    if (index == 1 && !isGeneralManager && !isStoreManager) {
      loadPendingTasks();
    }
  }

  void setSelectedDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }

  void clearNotifications() {
    _unreadNotifications = 0;
    notifyListeners();
  }

  void setTaskSearchQuery(String query) {
    _taskSearchQuery = query;
    notifyListeners();
  }

  void setSubmittedSearchQuery(String query) {
    _submittedSearchQuery = query;
    notifyListeners();
  }

  void setSubmittedTabFilter(int filterIndex) {
    _submittedTabFilter = filterIndex;
    notifyListeners();
  }

  TaskItem? getTaskById(String id) {
    try {
      return _tasks.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<bool> submitTask({
    required String taskId,
    int? skuCount,
    int? skuCountChecked,
    bool? discrepancyFound,
    String? discrepancyDetails,
    String? challengesNotes,
    String? actionsTaken,
    String? details,
    List<String>? photos,
    List<String>? files,
  }) async {
    final cleanId = taskId
        .replaceAll('api-task-', '')
        .replaceAll('task-', '')
        .replaceAll('sub-', '');
    final index = _tasks.indexWhere((t) =>
        t.id == taskId || (t.rawId != null && t.rawId.toString() == cleanId));
    TaskItem? task = index != -1 ? _tasks[index] : null;

    final int countChecked = skuCountChecked ?? skuCount ?? 0;
    final bool isDiscrepancy = discrepancyFound ?? false;
    final String notes =
        (challengesNotes != null && challengesNotes.trim().isNotEmpty)
            ? challengesNotes.trim()
            : (discrepancyDetails ?? '');
    final String actions = (actionsTaken != null &&
            actionsTaken.trim().isNotEmpty)
        ? actionsTaken.trim()
        : ((details != null && details.trim().isNotEmpty)
            ? details.trim()
            : 'Task completed successfully. All items organized and labeled.');

    final List<String> submitFiles = (files != null && files.isNotEmpty)
        ? List<String>.from(files)
        : ((photos != null && photos.isNotEmpty)
            ? List<String>.from(photos)
            : const <String>[]);

    final now = DateTime.now();
    if (task != null) {
      task.status = TaskStatus.submitted;
      task.skuCount = countChecked;
      task.discrepancyFound = isDiscrepancy;
      task.discrepancyDetails = notes;
      task.actionsTaken = actions;
      task.photoUrls = List.from(submitFiles);
      task.submittedAt = now;
      task.time = DateFormat('hh:mm a').format(now);
      task.syncStatus =
          offlineService.isOnline ? SyncStatus.synced : SyncStatus.pendingSync;
    } else {
      task = TaskItem(
        id: taskId.startsWith('api-task-') ? taskId : 'api-task-$cleanId',
        title: 'Task #$cleanId',
        time: DateFormat('hh:mm a').format(now),
        priority: TaskPriority.medium,
        status: TaskStatus.submitted,
        description: 'Store operations task',
        branch: currentUser.storeBranch,
        department: currentUser.department,
        skuCount: countChecked,
        discrepancyFound: isDiscrepancy,
        discrepancyDetails: notes,
        actionsTaken: actions,
        photoUrls: List.from(submitFiles),
        submittedAt: now,
        submitterName: currentUser.name,
      );
      _tasks.insert(0, task);
    }

    notifyListeners();

    // Module A Payload matching POST /api/v1/staff/task-submission/{id}/
    final payload = <String, dynamic>{
      'sku_count_checked': countChecked,
      'sku_count': countChecked,
      'discrepancy_found': isDiscrepancy,
      'challenges_notes': notes,
      'discrepancy_details': notes,
      'actions_taken': actions,
      'details': actions,
      'files': submitFiles,
      'status': 'completed',
    };

    bool apiSuccess = false;
    try {
      apiSuccess = await apiService.submitTask(taskId: cleanId, data: payload);
      if (apiSuccess) {
        task.status = TaskStatus.completed;
      }
    } catch (e) {
      AppLogger.w('Task submit API call error: $e');
    }

    if (!apiSuccess) {
      offlineService.enqueueSubmission(
        type: OfflineItemType.randomTask,
        title: task.title,
        submitter: _currentUser.name,
        payload: {
          'taskId': cleanId,
          ...payload,
        },
      );
    }

    // Refresh pending tasks and summary in background
    loadPendingTasks();
    loadDashboardSummary();
    notifyListeners();

    return apiSuccess;
  }

  Future<bool> deleteTask(dynamic taskId) async {
    final strId = taskId.toString();
    final cleanId = strId.replaceAll('api-task-', '').replaceAll('task-', '');

    // 1. Optimistically remove from local state
    final index = _tasks.indexWhere(
      (t) =>
          t.id == strId || (t.rawId != null && t.rawId.toString() == cleanId),
    );
    TaskItem? removedTask;
    if (index != -1) {
      removedTask = _tasks.removeAt(index);
      notifyListeners();
    }

    // 2. Dispatch DELETE /tasks/:id/ via API
    bool success = false;
    try {
      if (isGeneralManager) {
        success = await gmRepository.deleteTask(cleanId);
      } else if (isStoreManager) {
        success = await smRepository.deleteTask(cleanId);
      } else {
        success = await apiService.deleteTask(taskId: cleanId);
      }
    } catch (e) {
      AppLogger.w('⚠️ [APP STATE] Error calling delete task API: $e');
      success = false;
    }

    // 3. Rollback if failed
    if (!success && removedTask != null && offlineService.isOnline) {
      _tasks.insert(index < _tasks.length ? index : 0, removedTask);
      notifyListeners();
    }

    // Refresh dashboards in background
    if (isGeneralManager) {
      refreshGmDashboard();
    } else if (isStoreManager) {
      refreshSmDashboard();
    } else {
      loadPendingTasks();
      loadDashboardSummary();
    }
    notifyListeners();

    return success;
  }

  void clearDemoTasks() {
    _tasks.removeWhere(
        (t) => t.id.startsWith('task-') || t.id.startsWith('sub-'));
    notifyListeners();
  }

  void addNewTask(TaskItem task) {
    _tasks.insert(0, task);
    notifyListeners();
  }
}
