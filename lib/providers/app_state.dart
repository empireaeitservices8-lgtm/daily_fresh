import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/dashboard_summary_model.dart';
import '../models/operations_model.dart';
import '../models/sm_hub_models.dart';
import '../models/staff_checklist_model.dart';
import '../models/staff_dashboard_model.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';
import '../repositories/gm_repository.dart';
import '../repositories/sm_repository.dart';
import '../services/app_logger.dart';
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
  }

  // Module statuses for today
  bool _sectionArrangementSubmittedToday = false;
  bool _sectionRegistersUploadedToday = false;

  DateTime _selectedDate = DateTime.now();
  int _currentNavIndex = 0;
  int _unreadNotifications = 3;
  String _taskSearchQuery = '';
  String _submittedSearchQuery = '';
  int _submittedTabFilter = 0; // 0: All, 1: Today, 2: This Week

  List<GmBranchInfo> _branches = List.from(GmBranchInfo.defaultBranches);
  List<GmDepartmentInfo> _departments =
      List.from(GmDepartmentInfo.defaultDepartments);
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

  // Initial Task dataset carefully aligned with the mockups and GM requirements
  final List<TaskItem> _tasks = [
    // --- Pending Tasks (5) ---
    TaskItem(
      id: 'task-1',
      title: 'Stock Audit',
      time: '10:00 AM',
      priority: TaskPriority.high,
      status: TaskStatus.pending,
      description:
          'Verify and record the current stock levels for all categories and ensure accuracy.',
      branch: 'DayFresh Hypermarket #104 - City Center',
      department: 'Inventory & Warehouse',
      executionLevel: 'Mid-Level',
      assignedTo: 'Suresh Kumar (Inventory Lead)',
      assignedBy: 'Alexander Wright (GM)',
      skuCount: 250,
      discrepancyFound: true,
      discrepancyDetails: '5 items with quantity mismatch',
      actionsTaken: 'Corrected quantities and informed team',
      photoUrls: [
        'https://images.unsplash.com/photo-1578916171728-46686eac8d58?w=500&auto=format&fit=crop&q=60',
        'https://images.unsplash.com/photo-1542838132-92c53300491e?w=500&auto=format&fit=crop&q=60',
      ],
      category: 'Inventory',
    ),
    TaskItem(
      id: 'task-2',
      title: 'Aged Stock Clearance',
      time: '11:00 AM',
      priority: TaskPriority.high,
      status: TaskStatus.pending,
      description:
          'Check products nearing expiry date within 7 days and move to marked discount section.',
      branch: 'DayFresh Hypermarket #104 - City Center',
      department: 'Dry Grocery & Beverages',
      executionLevel: 'Lower-Level',
      assignedTo: 'Grocery Floor Associates Team',
      assignedBy: 'Marcus Vance (SM)',
      skuCount: 84,
      discrepancyFound: false,
      actionsTaken: 'Discount tags applied and shifted to front gondola',
      photoUrls: [
        'https://images.unsplash.com/photo-1583258292688-d0213dc5a3a8?w=500&auto=format&fit=crop&q=60',
      ],
      category: 'Merchandising',
    ),
    TaskItem(
      id: 'task-3',
      title: 'Display Re Arrangement',
      time: '01:00 PM',
      priority: TaskPriority.medium,
      status: TaskStatus.pending,
      description:
          'Realign promotional snack aisle end-caps according to May marketing planogram.',
      branch: 'DayFresh Supercenter - Edappally',
      department: 'Sales and Operations',
      executionLevel: 'Mid-Level',
      assignedTo: 'Priya Nair (Sales Sup)',
      assignedBy: 'Alexander Wright (GM)',
      category: 'Floor Setup',
    ),
    TaskItem(
      id: 'task-4',
      title: 'FEFO Tracking',
      time: '02:00 PM',
      priority: TaskPriority.medium,
      status: TaskStatus.pending,
      description:
          'First Expire First Out routine on Dairy, Chilled Beverages, and Prepared Salads.',
      branch: 'DayFresh Flagship Store - Calicut',
      department: 'Fresh Produce',
      executionLevel: 'Lower-Level',
      assignedTo: 'Produce Floor Associates Team',
      assignedBy: 'Marcus Vance (SM)',
      category: 'Fresh Food',
    ),
    TaskItem(
      id: 'task-5',
      title: 'Special Sales Target',
      time: '04:00 PM',
      priority: TaskPriority.low,
      status: TaskStatus.pending,
      description:
          'Review hourly sales report against daily target for household essentials.',
      branch: 'DayFresh Express - Trivandrum South',
      department: 'Customer Relations (CRM)',
      executionLevel: 'High-Level',
      assignedTo: 'CRM Team (All Agents)',
      assignedBy: 'Alexander Wright (GM)',
      category: 'Sales Analytics',
    ),

    // --- Submitted Tasks (7) ---
    TaskItem(
      id: 'sub-1',
      title: 'Stock Audit',
      time: '09:45 AM',
      priority: TaskPriority.high,
      status: TaskStatus.submitted,
      submittedAt: DateTime.now().subtract(const Duration(hours: 3)),
      description:
          'Verify and record the current stock levels for all categories and ensure accuracy.',
      skuCount: 250,
      discrepancyFound: false,
      discrepancyDetails: '',
      actionsTaken: 'Completed regular stock verification check',
      photoUrls: const [],
    ),
    TaskItem(
      id: 'sub-2',
      title: 'Aged Stock Clearance',
      time: '11:30 AM',
      priority: TaskPriority.high,
      status: TaskStatus.submitted,
      submittedAt: DateTime.now().subtract(const Duration(hours: 2, minutes: 30)),
      description:
          'Check products nearing expiry date within 7 days and move to clearance.',
      skuCount: 42,
      discrepancyFound: false,
      actionsTaken: 'Yellow tags affixed and logged in ERP',
      photoUrls: const [],
    ),
    TaskItem(
      id: 'sub-3',
      title: 'Display Re Arrangement',
      time: '01:15 PM',
      priority: TaskPriority.medium,
      status: TaskStatus.submitted,
      submittedAt: DateTime.now().subtract(const Duration(hours: 2)),
      description:
          'Realign promotional snack aisle end-caps according to planogram.',
      skuCount: 120,
      discrepancyFound: false,
      actionsTaken: 'Shelves wiped and header banners updated',
      photoUrls: const [],
    ),
    TaskItem(
      id: 'sub-4',
      title: 'FEFO Tracking',
      time: '02:45 PM',
      priority: TaskPriority.medium,
      status: TaskStatus.submitted,
      submittedAt: DateTime.now().subtract(const Duration(hours: 1, minutes: 30)),
      description:
          'First Expire First Out routine on Dairy and Chilled Beverages.',
      skuCount: 190,
      discrepancyFound: false,
      discrepancyDetails: '',
      actionsTaken: 'Fronted short-dated cartons and notified floor staff',
      photoUrls: const [],
    ),
    TaskItem(
      id: 'sub-5',
      title: 'Special Sales Target',
      time: '04:30 PM',
      priority: TaskPriority.low,
      status: TaskStatus.submitted,
      submittedAt: DateTime.now().subtract(const Duration(hours: 1)),
      description: 'Review afternoon sales report against daily target.',
      skuCount: 340,
      discrepancyFound: false,
      actionsTaken: 'Report printed and submitted to floor head',
      photoUrls: const [],
    ),
    TaskItem(
      id: 'sub-6',
      title: 'CRM Addition',
      time: '05:00 PM',
      priority: TaskPriority.low,
      status: TaskStatus.submitted,
      submittedAt: DateTime.now().subtract(const Duration(minutes: 45)),
      description: 'Customer loyalty program signup numbers consolidation.',
      skuCount: 45,
      discrepancyFound: false,
      actionsTaken: 'Registered 45 loyalty members in CRM portal',
      photoUrls: const [],
    ),
    TaskItem(
      id: 'sub-7',
      title: 'Cold Storage Inspection',
      time: '08:15 AM',
      priority: TaskPriority.high,
      status: TaskStatus.submitted,
      submittedAt: DateTime.now().subtract(const Duration(minutes: 15)),
      description: 'Freezer and chiller unit temperature validation log.',
      skuCount: 16,
      discrepancyFound: false,
      actionsTaken: 'Logged temperatures: Chiller 2.8°C, Freezer -19.2°C',
      photoUrls: const [],
    ),
  ];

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

  int get overdueTasksCount => _liveSummary?['overdue_tasks'] is int
      ? _liveSummary!['overdue_tasks'] as int
      : overdueTasks.length;

  int get submittedTasksCount {
    if (_staffDashboardData != null) {
      return _staffDashboardData!.tasks.completed;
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
        '⚠️ [SESSION EXPIRED] Session expired or rejected by server (401). Directing to login screen.');
    _isAuthenticated = false;
    _currentNavIndex = 0;
    TokenStorageService.instance.clearAuthSession(keepUsername: _rememberMe);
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

      // Check if JWT token has expired locally
      if (TokenStorageService.isJwtExpired(token)) {
        AppLogger.w(
            '🔒 [AUTH] Saved JWT token is expired. Clearing storage session.');
        await TokenStorageService.instance.clearAuthSession(keepUsername: true);
        apiService.clearTokens();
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

      // Verify the token with the server via /auth/me/
      final profile = await apiService.getStaffProfile();
      if (profile != null && profile.isNotEmpty) {
        final verifiedUser = UserModel.fromApi(profile);
        _currentUser = verifiedUser;
        _isAuthenticated = true;
        _currentNavIndex = 0;
        clearDemoTasks();
        AppLogger.i(
            '🚀 [AUTH] Auto-login verified with server for ${_currentUser.name} (${_currentUser.role})');

        final refresh = apiService.refreshToken ?? '';
        await TokenStorageService.instance.saveAuthSession(
          accessToken: token,
          refreshToken: refresh,
          user: verifiedUser,
          username: verifiedUser.username,
        );

        // Fetch dashboard summary and pending tasks
        loadDashboardSummary();
        loadPendingTasks();

        notifyListeners();
        return true;
      } else {
        // Token was rejected with 401 or invalid on server
        AppLogger.w(
            '⚠️ [AUTH] Saved token rejected by server (401/invalid). Directing to login screen.');
        await TokenStorageService.instance.clearAuthSession(keepUsername: true);
        apiService.clearTokens();
        _isAuthenticated = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      AppLogger.w('Auto-login error: $e');
    }
    await TokenStorageService.instance.clearAuthSession(keepUsername: true);
    apiService.clearTokens();
    _isAuthenticated = false;
    notifyListeners();
    return false;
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
      refreshGmMonitoringBranches();
      refreshGmMonitoringDepartments();
      refreshGmDashboard();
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

  Future<StaffChecklistResponseModel?> loadStaffChecklist({bool forceRefresh = false}) async {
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
        AppLogger.i('🏬 [APP STATE] Loaded staff checklist overview (${_staffChecklistData!.checklistItems.length} items)');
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
      final summary = await apiService.fetchDashboardSummary();
      if (summary != null) {
        _liveSummary = summary;
        if (StaffDashboardModel.isStaffDashboardJson(summary)) {
          _staffDashboardData = StaffDashboardModel.fromJson(summary);
          if (summary['profile'] is Map<String, dynamic>) {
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
        return summary;
      }
    } catch (e) {
      AppLogger.w(
          'Failed to load dashboard summary from /dashboard/summary/: $e');
    }
    return null;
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

  Future<void> loadStaffAllApis() async {
    try {
      // Step 2: Dashboard & Notifications
      final summary = await apiService.fetchDashboardSummary();
      if (summary != null) {
        _liveSummary = summary;
      }

      final notifs = await apiService.fetchNotifications();
      if (notifs.isNotEmpty) {
        _unreadNotifications = notifs.length;
      }

      // Step 4: Random Tasks (Pending & Completed)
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

      // Step 3: Daily Checklists
      await apiService.fetchChecklistTemplate();
      await apiService.fetchPendingChecklists();

      // Step 6: Register Updates (Module 9)
      await apiService.fetchRegisterTypes();
      await apiService.fetchRegisterSubmissions();

      // Step 5: Section Arrangement Photos (Module 8)
      await apiService.fetchSectionArrangements(
        branch: 1,
        date:
            '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
      );
    } catch (_) {
      // Graceful offline fallback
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
    } else if (u == 'sm' ||
        u == 'storemanager' ||
        u.contains('store') ||
        u.startsWith('sm') ||
        u.contains('sm@')) {
      _currentUser = UserModel.defaultSM;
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
    } else if (role == UserRole.storeManager) {
      _currentUser = UserModel.defaultSM;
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
    final lower = branchName.toLowerCase();
    if (lower.contains('uttar') ||
        lower.contains('ut001') ||
        lower.contains('104') ||
        lower.contains('city')) {
      return 1;
    }
    if (lower.contains('kerala') ||
        lower.contains('kl002') ||
        lower.contains('105') ||
        lower.contains('edappally')) {
      return 2;
    }
    if (lower.contains('calicut') ||
        lower.contains('106') ||
        lower.contains('flagship')) {
      return 3;
    }
    if (lower.contains('trivandrum') || lower.contains('107')) {
      return 4;
    }
    for (final b in _branches) {
      if (b.name.toLowerCase() == lower ||
          (b.branchCode != null && b.branchCode!.toLowerCase() == lower) ||
          b.id.toLowerCase() == lower ||
          b.location.toLowerCase() == lower) {
        return b.numericId > 0
            ? b.numericId
            : (int.tryParse(b.id.replaceAll('br-', '')) ?? 1);
      }
    }
    return _currentUser.branchId ?? 1;
  }

  int resolveDepartmentId(String? deptName, {int? defaultId}) {
    if (defaultId != null && defaultId > 0) return defaultId;
    if (deptName == null || deptName.isEmpty) {
      return _currentUser.departmentId ?? 1;
    }
    final lower = deptName.toLowerCase();
    if (lower.contains('inventory') || lower.contains('warehouse')) {
      return 1;
    }
    if (lower.contains('store')) {
      return 2;
    }
    if (lower.contains('sales') || lower.contains('operation')) {
      return 3;
    }
    if (lower.contains('produce')) {
      return 4;
    }
    if (lower.contains('dairy') || lower.contains('chilled')) {
      return 5;
    }
    if (lower.contains('meat') || lower.contains('butcher')) {
      return 6;
    }
    if (lower.contains('bakery')) {
      return 7;
    }
    for (final d in _departments) {
      if (d.name.toLowerCase() == lower ||
          d.id.toLowerCase() == lower) {
        return int.tryParse(d.id.replaceAll('dept-', '')) ?? 1;
      }
    }
    return _currentUser.departmentId ?? 1;
  }

  // GM State Management (Dio Integration)
  bool _isLoadingGmDashboard = false;
  String? _gmDashboardError;
  Map<String, dynamic>? _gmDashboardData;
  String _gmLevelFilter = 'All';

  bool get isLoadingGmDashboard => _isLoadingGmDashboard;
  String? get gmDashboardError => _gmDashboardError;
  Map<String, dynamic>? get gmDashboardData => _gmDashboardData;
  DashboardSummaryModel? get gmSummaryModel =>
      _gmDashboardData != null ? DashboardSummaryModel.fromJson(_gmDashboardData!) : null;
  DashboardSummaryModel? get smSummaryModel =>
      _smDashboardData != null ? DashboardSummaryModel.fromJson(_smDashboardData!) : null;
  DashboardSummaryModel? get staffSummaryModel =>
      _liveSummary != null ? DashboardSummaryModel.fromJson(_liveSummary!) : null;
  String get gmLevelFilter => _gmLevelFilter;

  void setGmLevelFilter(String level) {
    _gmLevelFilter = level;
    notifyListeners();
  }

  Future<void> refreshGmDashboard({bool forceRefresh = false}) async {
    _isLoadingGmDashboard = true;
    _gmDashboardError = null;
    notifyListeners();

    try {
      final summary = await gmRepository.fetchDashboardSummary();
      _gmDashboardData = summary;

      // Load tasks from GM API via Dio
      final apiTasks = await gmRepository.fetchTasks(
        level: _gmLevelFilter == 'All' ? null : _gmLevelFilter,
      );

      if (apiTasks.isNotEmpty) {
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
    } catch (e) {
      AppLogger.w('⚠️ [GM DASHBOARD] Failed to refresh: $e');
      _gmDashboardError =
          'Failed to load executive metrics. Please check network.';
    } finally {
      _isLoadingGmDashboard = false;
      notifyListeners();
    }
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
    TaskPriority priority = TaskPriority.high,
  }) async {
    final int resolvedBranchId = resolveBranchId(branch, defaultId: branchId);
    final int resolvedDepartmentId =
        resolveDepartmentId(department, defaultId: departmentId);

    // 1. Optimistically insert into local state immediately
    final tempTask = createTaskByGM(
      branch: branch,
      title: title,
      details: details,
      targetExecutionDate: targetExecutionDate,
      deadline: deadline,
      department: department,
      executionLevel: executionLevel,
      assignedTo: assignedTo,
      priority: priority,
      branchId: resolvedBranchId,
      departmentId: resolvedDepartmentId,
    );

    // 2. Transmit via Dio client matching POST /tasks/ payload
    try {
      final String levelKey = executionLevel.toLowerCase().contains('high')
          ? 'high_level'
          : (executionLevel.toLowerCase().contains('lower') ||
                  executionLevel.toLowerCase().contains('low')
              ? 'lower_level'
              : 'mid_level');

      final payload = {
        'branch': resolvedBranchId,
        'department': resolvedDepartmentId,
        'name': title,
        'details': details,
        'target_date': DateFormat('yyyy-MM-dd').format(targetExecutionDate),
        'deadline': deadline.toUtc().toIso8601String(),
        'level': levelKey,
        'status': 'pending',
      };

      final response = await gmRepository.createTask(payload);

      // 3. Update local task with server response (id, timestamps, server names)
      if (response.containsKey('id')) {
        final serverTask =
            TaskItem.fromApiJson(response, defaultStatus: TaskStatus.pending);
        final idx = _tasks.indexOf(tempTask);
        if (idx != -1) {
          _tasks[idx] = serverTask.copyWith(
            assignedTo:
                assignedTo.isNotEmpty ? assignedTo : serverTask.assignedTo,
            submitterName:
                assignedTo.isNotEmpty ? assignedTo : serverTask.submitterName,
            assignedBy: '${_currentUser.name} (HQ)',
          );
        } else {
          _tasks.insert(0, serverTask);
        }
      } else {
        tempTask.syncStatus = SyncStatus.synced;
      }

      await refreshGmDashboard();
      notifyListeners();
      return true;
    } catch (e) {
      AppLogger.w(
          '⚠️ [GM CREATE TASK] API submission failed: $e (stored locally)');
      tempTask.syncStatus = SyncStatus.failed;
      notifyListeners();
      return false;
    }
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
    _isLoadingSmDashboard = true;
    _smDashboardError = null;
    notifyListeners();

    try {
      final summary = await smRepository.fetchDashboardSummary();
      _smDashboardData = summary;

      final staff = await smRepository.fetchBranchStaff();
      _smStaffList = staff;

      final arrears = await smRepository.fetchArrearsList();
      _smArrearsList = arrears;

      // Sync branch tasks from API
      final branchTasks = await smRepository.fetchBranchTasks();
      if (branchTasks.isNotEmpty) {
        for (final newTask in branchTasks) {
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

      if (forceRefresh) {
        // Also refresh EOD reports & Audit Review on explicit pull-to-refresh
        await Future.wait([
          refreshSmEodReports(forceRefresh: true),
          refreshSmAuditReview(forceRefresh: true),
        ]);
      }
    } catch (e) {
      AppLogger.w('⚠️ [SM DASHBOARD] Sync error: $e');
      _smDashboardError =
          'Failed to sync store metrics. Operating in offline mode.';
    } finally {
      _isLoadingSmDashboard = false;
      notifyListeners();
    }
  }

  Future<SmEodReportsResponse?> refreshSmEodReports({bool forceRefresh = false}) async {
    if (_isLoadingSmEodReports && !forceRefresh) return _smEodReportsData;
    _isLoadingSmEodReports = true;
    _smEodReportsError = null;
    notifyListeners();

    try {
      final response = await smRepository.fetchEodReports();
      _smEodReportsData = response;
      AppLogger.i('🏬 [APP STATE] Updated SM EOD reports (${response.reports.length} items)');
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

  Future<SmAuditReviewResponse?> refreshSmAuditReview({bool forceRefresh = false}) async {
    if (_isLoadingSmAuditReview && !forceRefresh) return _smAuditReviewData;
    _isLoadingSmAuditReview = true;
    _smAuditReviewError = null;
    notifyListeners();

    try {
      final response = await smRepository.fetchAuditReview();
      _smAuditReviewData = response;
      AppLogger.i('🏬 [APP STATE] Updated SM Audit Review (${response.auditLogs.length} logs, ${response.arrears.length} arrears)');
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
    TaskPriority priority = TaskPriority.high,
  }) async {
    final int resolvedBranchId = resolveBranchId(branch, defaultId: branchId);
    final int resolvedDepartmentId =
        resolveDepartmentId(department, defaultId: departmentId);

    // 1. Optimistically insert into local task collection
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
      branchId: resolvedBranchId,
      department: department,
      departmentId: resolvedDepartmentId,
      createdDate: DateTime.now(),
      targetExecutionDate: targetExecutionDate,
      deadline: deadline,
      assignedTo: assignedTo,
      submitterName: assignedTo,
      executionLevel: executionLevel,
      assignedBy: '${_currentUser.name} (SM)',
      category: department,
      syncStatus: SyncStatus.pendingSync,
    );
    _tasks.insert(0, newTask);
    _unreadNotifications++;
    notifyListeners();

    // 2. Delegate via Dio API with matching payload
    try {
      final String levelKey = executionLevel.toLowerCase().contains('high')
          ? 'high_level'
          : (executionLevel.toLowerCase().contains('lower') ||
                  executionLevel.toLowerCase().contains('low')
              ? 'lower_level'
              : 'mid_level');

      final payload = {
        'branch': resolvedBranchId,
        'department': resolvedDepartmentId,
        'name': title,
        'details': details,
        'target_date': DateFormat('yyyy-MM-dd').format(targetExecutionDate),
        'deadline': deadline.toUtc().toIso8601String(),
        'level': levelKey,
        'status': 'pending',
      };

      final response = await smRepository.delegateTask(payload);

      // 3. Update local task with server response
      if (response.containsKey('id')) {
        final serverTask =
            TaskItem.fromApiJson(response, defaultStatus: TaskStatus.pending);
        final idx = _tasks.indexOf(newTask);
        if (idx != -1) {
          _tasks[idx] = serverTask.copyWith(
            assignedTo:
                assignedTo.isNotEmpty ? assignedTo : serverTask.assignedTo,
            submitterName:
                assignedTo.isNotEmpty ? assignedTo : serverTask.submitterName,
            assignedBy: '${_currentUser.name} (SM)',
          );
        } else {
          _tasks.insert(0, serverTask);
        }
      } else {
        newTask.syncStatus = SyncStatus.synced;
      }

      await refreshSmDashboard();
      notifyListeners();
      return true;
    } catch (e) {
      AppLogger.w('⚠️ [SM DELEGATE TASK] API error: $e (stored locally)');
      newTask.syncStatus = SyncStatus.failed;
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
    if (index == 1) {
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
    final cleanId = taskId.replaceAll('api-task-', '').replaceAll('task-', '').replaceAll('sub-', '');
    final index = _tasks.indexWhere((t) =>
        t.id == taskId || (t.rawId != null && t.rawId.toString() == cleanId));
    TaskItem? task = index != -1 ? _tasks[index] : null;

    final int countChecked = skuCountChecked ?? skuCount ?? 0;
    final bool isDiscrepancy = discrepancyFound ?? false;
    final String notes = (challengesNotes != null && challengesNotes.trim().isNotEmpty)
        ? challengesNotes.trim()
        : (discrepancyDetails ?? '');
    final String actions = (actionsTaken != null && actionsTaken.trim().isNotEmpty)
        ? actionsTaken.trim()
        : ((details != null && details.trim().isNotEmpty)
            ? details.trim()
            : 'Task completed successfully. All items organized and labeled.');

    final List<String> submitFiles = (files != null && files.isNotEmpty)
        ? List<String>.from(files)
        : ((photos != null && photos.isNotEmpty)
            ? List<String>.from(photos)
            : ['/media/task1_photo1.jpg', '/media/task1_photo2.jpg']);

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
