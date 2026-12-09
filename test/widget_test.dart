import 'package:flutter/material.dart';
import 'package:dayfresh_app/screens/staff/create_checklist_screen.dart';
import 'package:dayfresh_app/screens/gm/gm_dashboard_screen.dart';
import 'package:dayfresh_app/screens/store_manager/sm_hub_screen.dart';
import 'package:dayfresh_app/theme/gm_theme.dart';
import 'package:dayfresh_app/repositories/gm_repository.dart';
import 'package:dayfresh_app/repositories/sm_repository.dart';
import 'package:dayfresh_app/models/sm_hub_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dayfresh_app/models/dashboard_summary_model.dart';
import 'package:dayfresh_app/models/operations_model.dart';
import 'package:dayfresh_app/models/checklist_model.dart';
import 'package:dayfresh_app/models/task_model.dart';
import 'package:dayfresh_app/models/user_model.dart';
import 'package:dayfresh_app/providers/app_state.dart';
import 'package:dayfresh_app/api_endpoints/api_endpoints.dart';
import 'package:dayfresh_app/services/staff_api_service.dart';
import 'package:dayfresh_app/services/token_storage_service.dart';

class MockTestApiService implements StaffApiService {
  @override
  final String baseUrl = 'https://task001.pythonanywhere.com/api/v1';

  @override
  String? accessToken = 'mock-test-token';

  @override
  String? refreshToken = 'mock-refresh-token';

  @override
  LoginResponseRecord? lastLoginResponse;

  @override
  VoidCallback? onUnauthorized;

  @override
  Future<LoginResponseRecord> performLoginCall(
      {required String username, required String password}) async {
    if (password == 'wrong') {
      final rec = LoginResponseRecord(
        statusCode: 401,
        isSuccess: false,
        url: '$baseUrl/auth/login/',
        requestUsername: username,
        rawBody: '{"detail":"Invalid credentials."}',
        errorMessage: 'Invalid credentials.',
        latency: Duration.zero,
        timestamp: DateTime.now(),
      );
      lastLoginResponse = rec;
      return rec;
    }

    final UserModel user;
    if (username == 'gm') {
      user = UserModel.defaultGM;
    } else if (username == 'sm') {
      user = UserModel.defaultSM;
    } else {
      user = UserModel.defaultStaff;
    }

    final rec = LoginResponseRecord(
      statusCode: 200,
      isSuccess: true,
      url: '$baseUrl/auth/login/',
      requestUsername: username,
      rawBody: '{"access":"mock"}',
      latency: Duration.zero,
      timestamp: DateTime.now(),
      user: user,
    );
    lastLoginResponse = rec;
    return rec;
  }

  @override
  Future<UserModel> login(
      {required String username, required String password}) async {
    final rec = await performLoginCall(username: username, password: password);
    if (rec.isSuccess && rec.user != null) return rec.user!;
    throw Exception(rec.errorMessage ?? 'Authentication failed');
  }

  @override
  Future<bool> restoreSessionFromStorage() async => true;

  @override
  void clearTokens() {
    accessToken = null;
    refreshToken = null;
  }

  @override
  Future<Map<String, dynamic>?> getStaffProfile() async {
    if (accessToken == null || accessToken!.isEmpty) return null;
    return {
      "id": 16,
      "username": "aslam",
      "email": "aslam@gmail.com",
      "first_name": "Aslam",
      "last_name": "Aslam",
      "role": "staff",
      "branch": 2,
      "branch_name": "kerala Branch",
      "department": 3,
      "department_name": "Store",
      "phone": "7363556353"
    };
  }

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary() async => {
        "total": 0,
        "pending": 0,
        "submitted": 0,
        "arrears": 0,
        "compliance_percentage": 0,
        "compliance_tier": "at_risk",
        "critical_failures": 0,
        "pending_tasks": 1,
        "overdue_tasks": 0,
        "top_performers": 2,
        "at_risk_staff": 1,
        "trend_shifters": 0,
      };

  @override
  Future<Map<String, dynamic>?> fetchStaffChecklist() async => null;

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications({String? category}) async => [];

  @override
  Future<bool> markNotificationAsRead(String id) async => true;

  @override
  Future<List<TaskItem>> fetchTasks({String? status, String? level}) async {
    final pending = await fetchPendingTasks();
    List<TaskItem> list = pending;
    if (status == 'pending') {
      list = pending;
    } else if (status == 'inprogress' || status == 'in_progress') {
      list = [];
    } else if (status == 'completed') {
      list = [];
    } else if (status == 'overdue') {
      list = [];
    }
    if (level != null && level.isNotEmpty && level != 'all') {
      final cleanLvl = level.toLowerCase().replaceAll('-', '_');
      list = list
          .where((t) => t.executionLevel
              .toLowerCase()
              .replaceAll('-', '_')
              .contains(cleanLvl))
          .toList();
    }
    return list;
  }

  @override
  Future<List<TaskItem>> fetchPendingTasks() async => [
        TaskItem(
          id: 'api-task-5',
          title: 'Stock Audit',
          time: '11:59 PM',
          priority: TaskPriority.medium,
          status: TaskStatus.pending,
          description: 'new stock arrived',
          branch: 'Kerala Branch',
          department: 'Store',
          targetExecutionDate: DateTime.parse('2026-11-03'),
          deadline: DateTime.parse('2026-11-09T23:59:59+05:30').toLocal(),
          executionLevel: 'Mid-Level',
          assignedTo: 'newstaff1 (John Doe)',
          assignedBy: 'superadmin',
          category: 'Store',
        ),
      ];

  @override
  Future<List<TaskItem>> getStaffTasks({required String employeeId}) async =>
      [];

  @override
  Future<TaskItem?> fetchTaskDetails(dynamic id) async {
    final cleanId =
        id.toString().replaceFirst('api-task-', '').replaceFirst('task-', '');
    if (cleanId == '6') {
      return TaskItem(
        id: 'api-task-6',
        title: 'New Store Task',
        time: '11:59 PM',
        priority: TaskPriority.medium,
        status: TaskStatus.completed,
        description: 'new store',
        branch: 'NEWw B1',
        department: 'Inventory',
        targetExecutionDate: DateTime.parse('2026-11-04'),
        deadline: DateTime.parse('2026-11-11T23:59:59+05:30').toLocal(),
        executionLevel: 'Mid-Level',
        assignedTo: 'aslam (aslam aslam)',
        assignedBy: 'superadmin',
        category: 'Inventory',
        branchCode: 'BR 05',
        branchId: 4,
        departmentId: 2,
        assignments: [
          {
            "id": 2,
            "assignee": 16,
            "assignee_name": "aslam",
            "department": 2,
            "assigned_at": "2026-11-04T09:42:33.422535+05:30"
          }
        ],
      );
    }
    return (await fetchPendingTasks()).first;
  }

  String? lastSubmittedTaskId;
  Map<String, dynamic>? lastSubmittedTaskPayload;

  @override
  Future<bool> submitTask(
      {required String taskId, required Map<String, dynamic> data}) async {
    lastSubmittedTaskId = taskId;
    lastSubmittedTaskPayload = data;
    return true;
  }

  String? lastDeletedTaskId;

  @override
  Future<bool> deleteTask({required dynamic taskId}) async {
    lastDeletedTaskId = taskId.toString();
    return true;
  }

  @override
  Future<Map<String, dynamic>?> fetchChecklistTemplate() async => null;

  @override
  Future<List<Map<String, dynamic>>> fetchPendingChecklists() async => [];

  @override
  Future<bool> submitChecklist(
          {required String checklistId,
          required Map<String, dynamic> data}) async =>
      true;

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterTypes() async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterSubmissions() async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchSectionArrangements(
          {int branch = 1, String? date}) async =>
      [];

  @override
  Future<bool> requestArrearsOverride(
          {required String arrearsId, required String reason}) async =>
      true;

  @override
  Future<bool> requestPasswordReset({required String identifier}) async => true;

  @override
  Future<List<ChecklistItem>> getChecklists(
          {required String department}) async =>
      [];

  @override
  Future<bool> submitDisplayArrangement(
          {required Map<String, dynamic> data}) async =>
      true;

  @override
  Future<bool> submitRegister({required Map<String, dynamic> data}) async =>
      true;

  @override
  Future<bool> createTaskByGM({required Map<String, dynamic> data}) async =>
      true;

  @override
  Future<bool> reassignTaskByGM(
          {required String taskId, required Map<String, dynamic> data}) async =>
      true;

  @override
  Future<bool> approveArrearsByGM({required String reportId}) async => true;

  @override
  Future<bool> changePassword(
          {required String oldPassword, required String newPassword}) async =>
      true;

  @override
  Future<Map<String, dynamic>?> fetchStaffDashboard() async => null;

  @override
  Future<Map<String, dynamic>?> fetchStaffDisplayUpdates() async => null;

  @override
  Future<Map<String, dynamic>?> fetchStaffDailyOperations() async => null;

  @override
  Future<Map<String, dynamic>?> fetchStaffArrearsReport() async => null;

  @override
  Future<bool> markAllNotificationsRead() async => true;

  @override
  Future<Map<String, dynamic>?> fetchStaffTaskSubmission(
          dynamic taskId) async =>
      null;

  @override
  Future<bool> submitTaskProof(
          {required String taskId,
          required String details,
          List<String> files = const []}) async =>
      true;

  @override
  Future<Map<String, dynamic>?> createTodayStaffChecklist() async => {'id': 1};

  @override
  Future<List<Map<String, dynamic>>> fetchChecklists(
          {String tab = 'pending', String? date}) async =>
      [];

  @override
  Future<Map<String, dynamic>?> fetchChecklistDetail(dynamic id) async => null;

  @override
  Future<Map<String, dynamic>?> createRegisterSubmission(
          {required Map<String, dynamic> data}) async =>
      {'id': 1};

  @override
  Future<bool> uploadRegisterImages(
          {required dynamic registerSubmissionId,
          required List<String> filePaths}) async =>
      true;

  @override
  Future<Map<String, dynamic>?> createSectionArrangement({
    required dynamic branchId,
    required String date,
    required List<String> departments,
    List<String> imagePaths = const [],
  }) async =>
      {'id': 1};

  @override
  Future<bool> uploadSectionArrangementImages(
          {required dynamic arrangementId,
          required List<String> imagePaths}) async =>
      true;

  @override
  Future<List<Map<String, dynamic>>> fetchMyBranches() async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchMyDepartments() async => [];

  @override
  Future<Map<String, dynamic>?> fetchOwnUserRecord(int userId) async => null;

  @override
  Future<Map<String, dynamic>?> fetchBiometricStatus({String? deviceId}) async =>
      {'enabled': false};

  @override
  Future<Map<String, dynamic>?> registerBiometric({
    required String deviceId,
    required String deviceName,
    String? biometricKey,
  }) async =>
      {'biometric_key': biometricKey ?? 'mock-bio-key', 'device_id': deviceId};

  @override
  Future<LoginResponseRecord> loginWithBiometric({
    required String deviceId,
    required String biometricKey,
  }) async {
    return LoginResponseRecord(
      statusCode: 200,
      isSuccess: true,
      url: '$baseUrl/auth/biometric/login/',
      requestUsername: deviceId,
      rawBody: '{"access":"mock","biometric_login":true}',
      latency: Duration.zero,
      timestamp: DateTime.now(),
      user: UserModel.defaultStaff,
    );
  }

  @override
  Future<bool> disableBiometric({String? deviceId}) async => true;
}

class MockGmRepository extends GmRepository {
  final bool shouldFail;

  MockGmRepository({this.shouldFail = false});

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary({
    dynamic branch,
    dynamic department,
    String? date,
  }) async {
    if (shouldFail) throw Exception('API unavailable');
    return {
      'overall_overview': {
        'regional_branches': {'count': 2, 'status': 'Active'},
        'sop_departments': {'count': 4, 'status': 'Optimal'},
        'staff_on_duty': {'count': 18, 'status': 'Roster'},
        'compliance_rate': {'percentage': 95.0, 'status': 'On Track'},
      },
      'operational_task_pipeline': {
        'total': 10,
        'pending': 3,
        'in_progress': 2,
        'completed': 5,
        'overdue': 0,
      },
      'delegated_tasks_pipeline': {'total': 3},
    };
  }

  @override
  Future<List<TaskItem>> fetchTasks({
    String? status,
    String? level,
    String? scope,
  }) async {
    if (shouldFail) throw Exception('API unavailable');
    return [
      TaskItem(
        id: 'api-task-1',
        rawId: 1,
        title: 'Emergency Stock Audit',
        time: '10:00 AM',
        priority: TaskPriority.high,
        executionLevel: 'High-Level',
        description: 'Audit fresh inventory before peak hour',
        branch: 'DayFresh API Branch 1',
        department: 'Inventory & Warehouse',
      ),
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMasterBranches() async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchMasterDepartments() async => [];

  @override
  Future<List<GmBranchInfo>> fetchBranches() async {
    if (shouldFail) throw Exception('API unavailable');
    return [
      const GmBranchInfo(
        id: 'br-1',
        numericId: 1,
        branchCode: 'DF01',
        name: 'DayFresh API Branch 1',
        location: 'City Center',
        address: 'Main Street',
        managerName: 'Branch Manager',
        departmentCount: 4,
        staffCount: 18,
        pendingTasks: 2,
        completedTasks: 5,
        overdueTasks: 0,
        complianceRate: 0.95,
        performanceLevel: 'ACTIVE',
        departments: ['Inventory & Warehouse'],
      ),
    ];
  }

  @override
  Future<List<GmDepartmentInfo>> fetchDepartments() async {
    if (shouldFail) throw Exception('API unavailable');
    return [
      const GmDepartmentInfo(
        id: 'dept-1',
        name: 'Inventory & Warehouse',
        managerName: 'Dept Lead',
        managerPhone: '',
        assignedTasks: 5,
        pendingTasks: 1,
        completedTasks: 4,
        overdueTasks: 0,
        checklistStatus: 'Completed',
        sectionArrangementStatus: 'On-Time',
        sectionRegisterStatus: 'Submitted',
        performanceScore: 0.95,
        icon: Icons.warehouse_rounded,
        accentColor: Color(0xFF2563EB),
      ),
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications({String? category}) async => [];

  @override
  Future<Map<String, dynamic>> createTask(Map<String, dynamic> taskData) async {
    if (shouldFail) throw Exception('API unavailable');
    return {
      'id': 901,
      'name': taskData['name'],
      'details': taskData['details'],
      'level': taskData['level'],
      'status': 'pending',
      'branch': taskData['branch'],
      'department': taskData['department'],
    };
  }

  @override
  Future<List<GmDailyReportSubmissionItem>> fetchDailyReports({
    int? branch,
    String? status,
  }) async =>
      [];

  @override
  Future<List<GmSectionDisplayItem>> fetchSectionArrangements({
    int? branch,
    String? status,
  }) async =>
      [];

  @override
  Future<List<GmRegisterSubmissionItem>> fetchSectionRegisters({
    int? branch,
    dynamic registerType,
  }) async =>
      [];
}

class _CustomMasterGmRepo extends MockGmRepository {
  @override
  Future<List<Map<String, dynamic>>> fetchMasterBranches() async => [
        {'id': 1, 'code': 'UT001', 'name': 'Uttar Pradesh Branch'},
        {'id': 2, 'code': 'KL002', 'name': 'kerala Branch'},
      ];

  @override
  Future<List<Map<String, dynamic>>> fetchMasterDepartments() async => [
        {'id': 1, 'name': 'Inventory'},
        {'id': 2, 'name': 'Store'},
        {'id': 3, 'name': 'Sales and Operations'},
      ];
}

class _MockSmApiRepo extends SmRepository {
  final bool shouldFail;

  _MockSmApiRepo({this.shouldFail = false});

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary() async {
    if (shouldFail) throw Exception('API unavailable');
    return {
      'overall_overview': {
        'regional_branches': {'count': 1, 'status': 'Active'},
        'sop_departments': {'count': 1, 'status': 'Optimal'},
        'staff_on_duty': {'count': 4, 'status': 'Roster'},
        'compliance_rate': {'percentage': 90, 'status': 'On Track'},
      },
      'operational_task_pipeline': {
        'total': 5,
        'pending': 2,
        'in_progress': 0,
        'completed': 3,
        'overdue': 0,
      },
      'total_staff': 4,
      'compliance_rate': 0.90,
    };
  }

  @override
  Future<List<Map<String, dynamic>>> fetchBranchStaff({
    int? branchId,
    int? departmentId,
  }) async =>
      [
        {
          'id': 25,
          'username': 'dept_staff_01',
          'first_name': 'Dept',
          'last_name': 'Staff',
          'role': 'staff',
          'department_name': 'Store Management',
          'visible_password': 'TempPass@123',
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> fetchArrearsList() async => [
        {
          'id': 101,
          'report_title': 'Audit Check',
          'reason': 'Late submission',
          'requires_override': true,
        },
      ];

  @override
  Future<List<TaskItem>> fetchBranchTasks({
    String? status,
    String? level,
    String? scope,
  }) async =>
      [];

  @override
  Future<Map<String, dynamic>> delegateTask(Map<String, dynamic> data) async {
    if (shouldFail) throw Exception('API unavailable');
    return {
      'id': 501,
      'name': data['name'],
      'details': data['details'],
      'level': data['level'],
      'status': 'pending',
      'branch': data['branch'],
      'department': data['department'],
    };
  }

  @override
  Future<bool> requestArrearsOverride({
    required String arrearsId,
    required String reason,
  }) async =>
      !shouldFail;

  @override
  Future<SmEodReportsResponse> fetchEodReports() async =>
      const SmEodReportsResponse(cutoffTime: '13:00', totalReports: 0, reports: []);

  @override
  Future<SmAuditReviewResponse> fetchAuditReview() async =>
      const SmAuditReviewResponse(
          totalAuditLogs: 0, auditLogs: [], totalArrears: 0, arrears: []);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  group('AppState Task Management Tests', () {
    test('Initial state starts clean without dummy tasks', () {
      final state = AppState();

      expect(state.totalTasksCount, 0);
      expect(state.pendingTasksCount, 0);
      expect(state.submittedTasksCount, 0);
      expect(state.progressPercentage, 0);
    });

    test('Submitting a task updates state and progress dynamically', () {
      final state = AppState();
      state.addNewTask(
        TaskItem(
          id: 'task-1',
          title: 'Stock Audit',
          time: '10:00 AM',
          priority: TaskPriority.high,
          status: TaskStatus.pending,
          description: 'Verify stock levels',
        ),
      );
      state.addNewTask(
        TaskItem(
          id: 'task-2',
          title: 'Aged Stock Clearance',
          time: '11:00 AM',
          priority: TaskPriority.medium,
          status: TaskStatus.pending,
          description: 'Clear expired items',
        ),
      );

      // Submit Stock Audit task
      state.submitTask(
        taskId: 'task-1',
        skuCount: 250,
        discrepancyFound: true,
        discrepancyDetails: '5 items with quantity mismatch',
        actionsTaken: 'Corrected quantities and informed team',
        photos: ['photo1.jpg', 'photo2.jpg'],
      );

      final task = state.getTaskById('task-1');
      expect(task, isNotNull);
      expect(task!.status, TaskStatus.submitted);
      expect(task.skuCount, 250);
      expect(task.discrepancyFound, true);

      // Pending should now be 1, submitted should be 1
      expect(state.pendingTasksCount, 1);
      expect(state.submittedTasksCount, 1);
      expect(state.progressPercentage, 50); // 1/2 = 50%
    });

    test('Date selection updates correctly', () {
      final state = AppState();
      final newDate = DateTime(2024, 6, 1);
      state.setSelectedDate(newDate);
      expect(state.selectedDate, newDate);
    });

    test('Nav index changes correctly', () {
      final state = AppState();
      state.setNavIndex(1);
      expect(state.currentNavIndex, 1);
    });
  });

  group('GM Module and Role Tests', () {
    test('GM Authentication and Access Rights', () {
      final state = AppState();
      final success = state.loginWithCredentials(
          username: 'gm@store.com', password: 'password123');

      expect(success, isTrue);
      expect(state.isAuthenticated, isTrue);
      expect(state.isGeneralManager, isTrue);
      expect(state.currentUser.name, 'Alexander Wright');
      expect(state.currentUser.employeeId, 'DF-GM-001');
    });

    test(
        'GM Task Creation adds task dynamically with execution level and metadata',
        () {
      final state = AppState();
      final initialCount = state.totalTasksCount;
      final targetDate = DateTime.now();
      final deadlineDate = targetDate.add(const Duration(hours: 4));

      state.createTaskByGM(
        branch: 'DayFresh Hypermarket #104 - City Center',
        title: 'Emergency Cold Storage Compressor Inspection',
        details:
            'Verify ammonia refrigerant pressure and inspect condenser fans.',
        targetExecutionDate: targetDate,
        deadline: deadlineDate,
        department: 'Dairy & Chilled Foods',
        executionLevel: 'Mid-Level',
        assignedTo: 'Ahmed Khan (Dairy Manager)',
        priority: TaskPriority.high,
      );

      expect(state.totalTasksCount, initialCount + 1);
      final newTask = state.allTasks.first;
      expect(newTask.title, 'Emergency Cold Storage Compressor Inspection');
      expect(newTask.branch, 'DayFresh Hypermarket #104 - City Center');
      expect(newTask.department, 'Dairy & Chilled Foods');
      expect(newTask.executionLevel, 'Mid-Level');
      expect(newTask.assignedTo, 'Ahmed Khan (Dairy Manager)');
      expect(newTask.priority, TaskPriority.high);
      expect(newTask.status, TaskStatus.pending);
    });

    test('GM Task Reassignment updates assignee, execution level, and note',
        () {
      final state = AppState();
      final created = state.createTaskByGM(
        branch: 'Branch 1',
        title: 'Stock Audit',
        details: 'Audit stock',
        targetExecutionDate: DateTime.now(),
        deadline: DateTime.now().add(const Duration(hours: 4)),
        department: 'Inventory',
        executionLevel: 'Lower-Level',
        assignedTo: 'Initial Staff',
      );
      final taskId = created.id;

      state.reassignTask(
        taskId: taskId,
        newAssignee: 'Vikram Mehta (SM)',
        newExecutionLevel: 'Mid-Level',
        note: 'Escalated to shift lead due to priority SLA',
      );

      final updatedTask = state.getTaskById(taskId);
      expect(updatedTask, isNotNull);
      expect(updatedTask!.assignedTo, 'Vikram Mehta (SM)');
      expect(updatedTask.executionLevel, 'Mid-Level');
      expect(updatedTask.actionsTaken, contains('Escalated to shift lead'));
    });

    test(
        'GM Operational Scope starts empty and loads branches and departments from API',
        () async {
      final state = AppState(gmRepository: MockGmRepository());
      expect(state.branches, isEmpty);
      expect(state.departments, isEmpty);

      await state.refreshGmMonitoringBranches();
      await state.refreshGmMonitoringDepartments();

      expect(state.branches.length, 1);
      expect(state.departments.length, 1);
      expect(state.branches.first.isTopPerformance, isTrue);
    });
  });

  group('Unified API Login & Differentiated Flow Tests', () {
    test(
        'Single API login dynamically routes GM credentials to General Manager flow',
        () async {
      final state = AppState(apiService: MockTestApiService());
      final user = await state.loginWithApi(username: 'gm', password: 'gm123');

      expect(state.isAuthenticated, isTrue);
      expect(user.isGeneralManager, isTrue);
      expect(state.isGeneralManager, isTrue);
      expect(state.isStoreManager, isFalse);
      expect(state.isStaff, isFalse);
      expect(state.currentUser.name, 'Alexander Wright');
      expect(state.currentNavIndex, 0);
    });

    test(
        'Single API login dynamically routes SM credentials to Store Manager flow',
        () async {
      final state = AppState(apiService: MockTestApiService());
      final user = await state.loginWithApi(username: 'sm', password: 'sm123');

      expect(state.isAuthenticated, isTrue);
      expect(user.isStoreManager, isTrue);
      expect(state.isStoreManager, isTrue);
      expect(state.isGeneralManager, isFalse);
      expect(state.isStaff, isFalse);
      expect(state.currentUser.name, 'Marcus Vance');
      expect(state.currentNavIndex, 0);
    });

    test('Single API login dynamically routes Staff credentials to Staff flow',
        () async {
      final state = AppState(apiService: MockTestApiService());
      final user =
          await state.loginWithApi(username: 'staff', password: 'password123');

      expect(state.isAuthenticated, isTrue);
      expect(user.isStaff, isTrue);
      expect(state.isStaff, isTrue);
      expect(state.isGeneralManager, isFalse);
      expect(state.isStoreManager, isFalse);
      expect(state.currentUser.name, 'aslam aslam');
      expect(state.currentNavIndex, 0);
    });

    test('Single API login rejects invalid credentials with exception',
        () async {
      final state = AppState(apiService: MockTestApiService());
      expect(
        () async =>
            await state.loginWithApi(username: 'staff', password: 'wrong'),
        throwsA(isA<Exception>()),
      );
    });

    test('Staff login sets up user and workspace cleanly without cascade',
        () async {
      final state = AppState(apiService: MockTestApiService());
      final user =
          await state.loginWithApi(username: 'staff', password: 'password123');

      expect(state.isAuthenticated, isTrue);
      expect(user.isStaff, isTrue);
      expect(state.isStaff, isTrue);
      expect(state.currentUser.name, 'aslam aslam');
      expect(state.allTasks.isNotEmpty, isTrue);
    });

    test(
        'User profile correctly parses /auth/me payload with all operational metadata',
        () {
      final meJson = {
        "id": 16,
        "username": "aslam",
        "email": "aslam@gmail.com",
        "first_name": "aslam",
        "last_name": "aslam",
        "role": "staff",
        "branch": 2,
        "branch_name": "kerala Branch",
        "department": 3,
        "department_name": "Store",
        "phone": "7363556353"
      };

      final user = UserModel.fromApi(meJson);
      expect(user.id, 16);
      expect(user.name, 'aslam aslam');
      expect(user.username, 'aslam');
      expect(user.email, 'aslam@gmail.com');
      expect(user.phone, '7363556353');
      expect(user.role, 'Store Operations Staff');
      expect(user.branchId, 2);
      expect(user.storeBranch, 'kerala Branch');
      expect(user.departmentId, 3);
      expect(user.department, 'Store');
      expect(user.employeeId, 'DF-STF-16');
      expect(user.isStaff, isTrue);
    });

    test('loadDashboardSummary loads /dashboard/summary and updates stats',
        () async {
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      expect(state.liveSummary, isNull);
      await state.loadDashboardSummary();

      expect(state.liveSummary, isNotNull);
      expect(state.totalTasksCount, 0);
      expect(state.pendingTasksCount, 0);
      expect(state.submittedTasksCount, 0);
      expect(state.progressPercentage, 0);
      expect(state.complianceTier, 'at_risk');
      expect(state.pendingTasksQueueCount, 1);
      expect(state.overdueTasksCount, 0);
      expect(state.topPerformersCount, 2);
      expect(state.atRiskStaffCount, 1);
    });

    test('loadPendingTasks loads /tasks/pending and updates pendingTasks list',
        () async {
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      expect(state.pendingTasks.length, 0);
      final live = await state.loadPendingTasks();

      expect(live.length, 1);
      expect(live.first.id, 'api-task-5');
      expect(live.first.title, 'Stock Audit');
      expect(live.first.description, 'new stock arrived');
      expect(live.first.branch, 'Kerala Branch');
      expect(live.first.department, 'Store');
      expect(live.first.assignedTo, 'newstaff1 (John Doe)');
      expect(live.first.assignedBy, 'superadmin');
      expect(live.first.executionLevel, 'Mid-Level');
      expect(live.first.status, TaskStatus.pending);

      // Verify AppState pending tasks has been replaced with the live list
      expect(state.pendingTasks.length, 1);
      expect(state.pendingTasks.first.title, 'Stock Audit');
    });

    test('checkAutoLogin checks storage token and restores session', () async {
      SharedPreferences.setMockInitialValues({});
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      // Initially no saved token
      expect(state.isAuthenticated, isFalse);
      final restoredFirst = await state.checkAutoLogin();
      expect(restoredFirst, isFalse);
      expect(state.isAuthenticated, isFalse);

      // Simulate successful login session save
      final testUser = UserModel(
        name: 'Aslam Aslam',
        phone: '7363556353',
        role: 'Store Operations Staff',
        storeBranch: 'Kerala Branch',
        employeeId: 'DF-STF-16',
      );

      await TokenStorageService.instance.saveAuthSession(
        accessToken: 'valid-test-access-token',
        refreshToken: 'valid-test-refresh-token',
        user: testUser,
        username: 'aslam',
      );

      // Verify token exists in storage
      expect(await TokenStorageService.instance.hasSavedSession(), isTrue);

      // Call checkAutoLogin as splash screen does on restart
      final restoredSecond = await state.checkAutoLogin();
      expect(restoredSecond, isTrue);
      expect(state.isAuthenticated, isTrue);
      expect(state.currentUser.name, 'Aslam Aslam');
      expect(mockApi.accessToken, 'valid-test-access-token');

      // Logout should clear saved token
      state.logout();
      expect(state.isAuthenticated, isFalse);
      expect(await TokenStorageService.instance.hasSavedSession(), isFalse);
      expect(await state.checkAutoLogin(), isFalse);
    });

    test(
        'clearDemoTasks removes mock data so staff section only displays real tasks',
        () async {
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      // Initially clean with zero mock tasks
      expect(state.allTasks.isEmpty, isTrue);

      // Even if legacy task- / sub- entries exist locally, login clears them
      state.addNewTask(TaskItem(
        id: 'task-1',
        title: 'Legacy',
        time: '10:00 AM',
        priority: TaskPriority.low,
        description: 'Demo',
      ));
      state.addNewTask(TaskItem(
        id: 'sub-1',
        title: 'Legacy Sub',
        time: '10:00 AM',
        priority: TaskPriority.low,
        description: 'Demo',
      ));

      // Authenticate staff with API
      await state.loginWithApi(username: 'staff', password: 'password123');

      // Demo tasks must be completely cleared
      expect(state.allTasks.any((t) => t.id.startsWith('task-')), isFalse);
      expect(state.allTasks.any((t) => t.id.startsWith('sub-')), isFalse);

      // Real task from API exists
      expect(state.pendingTasks.length, 1);
      expect(state.pendingTasks.first.id, 'api-task-5');
      expect(state.pendingTasks.first.title, 'Stock Audit');

      // Submitted tasks starts empty with 0 dummy records
      expect(state.submittedTasks.isEmpty, isTrue);

      // Submitting the live task updates submittedTasks dynamically
      state.submitTask(
        taskId: 'api-task-5',
        skuCount: 150,
        discrepancyFound: false,
        actionsTaken: 'Verified store stock',
      );

      expect(state.submittedTasks.length, 1);
      expect(state.submittedTasks.first.title, 'Stock Audit');
      expect(state.submittedTasks.first.skuCount, 150);
      expect(state.submittedTasks.first.status, TaskStatus.submitted);
    });

    test('checkAutoLogin checks storage token and restores session', () async {
      SharedPreferences.setMockInitialValues({});
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      // Initially no saved token
      expect(state.isAuthenticated, isFalse);
      final restoredFirst = await state.checkAutoLogin();
      expect(restoredFirst, isFalse);
      expect(state.isAuthenticated, isFalse);

      // Simulate successful login session save
      final testUser = UserModel(
        name: 'Aslam Aslam',
        phone: '7363556353',
        role: 'Store Operations Staff',
        storeBranch: 'Kerala Branch',
        employeeId: 'DF-STF-16',
      );

      await TokenStorageService.instance.saveAuthSession(
        accessToken: 'valid-test-access-token',
        refreshToken: 'valid-test-refresh-token',
        user: testUser,
        username: 'aslam',
      );

      // Verify token exists in storage
      expect(await TokenStorageService.instance.hasSavedSession(), isTrue);

      // Call checkAutoLogin as splash screen does on restart
      final restoredSecond = await state.checkAutoLogin();
      expect(restoredSecond, isTrue);
      expect(state.isAuthenticated, isTrue);
      expect(state.currentUser.name, 'Aslam Aslam');
      expect(mockApi.accessToken, 'valid-test-access-token');

      // Logout should clear saved token
      state.logout();
      expect(state.isAuthenticated, isFalse);
      expect(await TokenStorageService.instance.hasSavedSession(), isFalse);
      expect(await state.checkAutoLogin(), isFalse);
    });

    test(
        'clearDemoTasks removes mock data so staff section only displays real tasks',
        () async {
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      // Initially clean with zero mock tasks
      expect(state.allTasks.isEmpty, isTrue);

      // Even if legacy task- / sub- entries exist locally, login clears them
      state.addNewTask(TaskItem(
        id: 'task-1',
        title: 'Legacy',
        time: '10:00 AM',
        priority: TaskPriority.low,
        description: 'Demo',
      ));
      state.addNewTask(TaskItem(
        id: 'sub-1',
        title: 'Legacy Sub',
        time: '10:00 AM',
        priority: TaskPriority.low,
        description: 'Demo',
      ));

      // Authenticate staff with API
      await state.loginWithApi(username: 'staff', password: 'password123');

      // Demo tasks must be completely cleared
      expect(state.allTasks.any((t) => t.id.startsWith('task-')), isFalse);
      expect(state.allTasks.any((t) => t.id.startsWith('sub-')), isFalse);

      // Real task from API exists
      expect(state.pendingTasks.length, 1);
      expect(state.pendingTasks.first.id, 'api-task-5');
      expect(state.pendingTasks.first.title, 'Stock Audit');

      // Submitted tasks starts empty with 0 dummy records
      expect(state.submittedTasks.isEmpty, isTrue);

      // Submitting the live task updates submittedTasks dynamically
      state.submitTask(
        taskId: 'api-task-5',
        skuCount: 150,
        discrepancyFound: false,
        actionsTaken: 'Verified store stock',
      );

      expect(state.submittedTasks.length, 1);
      expect(state.submittedTasks.first.title, 'Stock Audit');
      expect(state.submittedTasks.first.skuCount, 150);
      expect(state.submittedTasks.first.status, TaskStatus.submitted);
    });

    test(
        'loadTasksByStatus queries backend with status filter and parses paginated results',
        () async {
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      // Pending
      final pending = await state.loadTasksByStatus(status: 'pending');
      expect(pending.length, 1);
      expect(pending.first.status, TaskStatus.pending);
      expect(pending.first.title, 'Stock Audit');

      // Inprogress
      final inprog = await state.loadTasksByStatus(status: 'inprogress');
      expect(inprog, isEmpty);

      // Completed
      final comp = await state.loadTasksByStatus(status: 'completed');
      expect(comp, isEmpty);

      // Overdue
      final overdue = await state.loadTasksByStatus(status: 'overdue');
      expect(overdue, isEmpty);
    });

    test(
        'fetchTaskDetails fetches /tasks/{id}/ and updates task in state with assignments & branch info',
        () async {
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      final task = await state.fetchTaskDetails(6);
      expect(task, isNotNull);
      expect(task!.id, 'api-task-6');
      expect(task.title, 'New Store Task');
      expect(task.status, TaskStatus.completed);
      expect(task.branch, 'NEWw B1');
      expect(task.branchCode, 'BR 05');
      expect(task.department, 'Inventory');
      expect(task.assignments, isNotNull);
      expect(task.assignments!.length, 1);
      expect(task.assignments!.first['assignee_name'], 'aslam');
      expect(task.assignments!.first['department'], 2);

      // Verify that task is added/updated in state
      expect(state.allTasks.any((t) => t.id == 'api-task-6'), isTrue);
    });

    test(
        'checkAutoLogin prompts fresh login on expired JWT while preserving saved storage',
        () async {
      SharedPreferences.setMockInitialValues({});
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      const savedJwt =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ0b2tlbl90eXBlIjoiYWNjZXNzIiwiZXhwIjoxMDAwMDAwMDAwLCJ1c2VyX2lkIjoxNn0.mock_signature';

      await TokenStorageService.instance.saveAuthSession(
        accessToken: savedJwt,
        refreshToken: 'mock-refresh-token',
        user: UserModel.defaultStaff,
        username: 'aslam',
      );

      final canLogin = await state.checkAutoLogin();
      expect(canLogin, isFalse);
      expect(state.isAuthenticated, isFalse);
      expect(await TokenStorageService.instance.getAccessToken(), savedJwt);
    });

    test('401 Unauthorized routes back to login without clearing saved storage',
        () async {
      SharedPreferences.setMockInitialValues({});
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      await state.loginWithApi(username: 'aslam', password: 'password123');
      expect(state.isAuthenticated, isTrue);

      const savedJwt = 'mock-saved-jwt-token';
      await TokenStorageService.instance.saveAuthSession(
        accessToken: savedJwt,
        refreshToken: 'mock-refresh-token',
        user: UserModel.defaultStaff,
        username: 'aslam',
      );

      // Simulate 401 callback from API client
      mockApi.onUnauthorized?.call();

      expect(state.isAuthenticated, isFalse);
      expect(await TokenStorageService.instance.getAccessToken(), savedJwt);
    });

    test(
        'pendingTasksQueueCount accurately returns 1 even when summary has pending:0 and pending_tasks:1',
        () async {
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);
      state.clearDemoTasks();

      await state.loadDashboardSummary();
      await state.loadPendingTasks();

      // Ensure pending tasks queue count is 1
      expect(state.pendingTasks.length, 1);
      expect(state.pendingTasksQueueCount, 1);
      expect(state.totalTasksCount, 0);
    });

    test('loadTasksByStatus supports level filtering', () async {
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      // Mid-level matches Stock Audit
      final midLevelTasks =
          await state.loadTasksByStatus(status: 'pending', level: 'mid_level');
      expect(midLevelTasks.length, 1);
      expect(midLevelTasks.first.executionLevel, 'Mid-Level');

      // High-level has no tasks
      final highLevelTasks =
          await state.loadTasksByStatus(status: 'pending', level: 'high_level');
      expect(highLevelTasks, isEmpty);
    });
  });

  group('Staff Interface Module B Checklist Creation Tests', () {
    test(
        'DepartmentChecklistTemplates provides valid default templates for all 9 departments matching Section B spec',
        () {
      final departments = DepartmentChecklistTemplates.departments;
      expect(departments.length, 9);
      expect(departments, contains('Store'));
      expect(departments, contains('Inventory'));
      expect(departments, contains('Warehouse & Packing'));
      expect(departments, contains('Fresh Produce'));
      expect(departments, contains('Dairy & Chilled Foods'));
      expect(departments, contains('Bakery'));
      expect(departments, contains('Sales & Operations'));
      expect(departments, contains('CRM'));
      expect(departments, contains('HR'));

      // Check report names
      expect(
          DepartmentChecklistTemplates.getDefaultReportNameForDepartment(
              'Inventory'),
          'Daily Inventory Operations Report');
      expect(
          DepartmentChecklistTemplates.getDefaultReportNameForDepartment(
              'Warehouse & Packing'),
          'Daily Warehouse and Packing Operations Report');
      expect(
          DepartmentChecklistTemplates.getDefaultReportNameForDepartment(
              'Sales & Operations'),
          'Daily Sales Supervisors Report');
      expect(
          DepartmentChecklistTemplates.getDefaultReportNameForDepartment('CRM'),
          'Daily CRM Report');
      expect(
          DepartmentChecklistTemplates.getDefaultReportNameForDepartment('HR'),
          'Daily HR Reports');
      expect(
          DepartmentChecklistTemplates.getDefaultReportNameForDepartment(
              'Store'),
          'Daily Store Manager Report');

      // Check SOP checkpoints
      final invSop =
          DepartmentChecklistTemplates.getSopCheckpointsForDepartment(
              'Inventory');
      expect(invSop.isNotEmpty, isTrue);
      expect(
          invSop.any((c) =>
              c.title.toLowerCase().contains('inward') ||
              c.title.toLowerCase().contains('ledger')),
          isTrue);

      final produceSop =
          DepartmentChecklistTemplates.getSopCheckpointsForDepartment(
              'Fresh Produce');
      expect(produceSop.isNotEmpty, isTrue);
      expect(
          produceSop.any((c) =>
              c.title.toLowerCase().contains('misting') ||
              c.title.toLowerCase().contains('freshness')),
          isTrue);

      final dairySop =
          DepartmentChecklistTemplates.getSopCheckpointsForDepartment(
              'Dairy & Chilled Foods');
      expect(dairySop.isNotEmpty, isTrue);
      expect(
          dairySop.any((c) =>
              c.title.toLowerCase().contains('chiller') ||
              c.title.toLowerCase().contains('temp')),
          isTrue);
    });

    test('ChecklistItem model holds all Section B metadata', () {
      final now = DateTime.now();
      final item = ChecklistItem(
        id: 'chk-test-1',
        title: 'Daily Inventory Operations Report',
        section: 'Inventory',
        dueTime: '11:00 PM',
        status: ChecklistStatus.pending,
        branch: 'kerala Branch',
        submitterName: 'newstaff1 (John Doe)',
        operationDate: DateTime(2026, 11, 3),
        submissionDate: now,
        challenges: 'Delayed delivery from central warehouse.',
        attachments: ['delivery_slip.xlsx', 'dock_gate.jpg'],
        subItems: [
          ChecklistSubItem(
            id: 'sop-1',
            title: 'Verify stock inward records',
            isCompleted: true,
            answer: ChecklistAnswer.yes,
            note: 'All 50 crates matched',
          ),
          ChecklistSubItem(
            id: 'sop-2',
            title: 'Check physical damages',
            isCompleted: false,
            answer: ChecklistAnswer.no,
            note: '1 carton was punctured',
          ),
        ],
      );

      expect(item.branch, 'kerala Branch');
      expect(item.submitterName, 'newstaff1 (John Doe)');
      expect(item.operationDate, DateTime(2026, 11, 3));
      expect(item.submissionDate, now);
      expect(item.challenges, 'Delayed delivery from central warehouse.');
      expect(item.attachments!.length, 2);
      expect(item.subItems.first.note, 'All 50 crates matched');
      expect(item.subItems.last.answer, ChecklistAnswer.no);
    });

    testWidgets(
        'CreateChecklistScreen renders correctly with staff auto-filled info and SOP checkpoints',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      await tester.pumpWidget(
        MaterialApp(
          home: CreateChecklistScreen(
            state: state,
            initialDepartment: 'Store',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Screen Title
      expect(find.text('Create Daily Checklist'), findsOneWidget);
      expect(find.textContaining('Module B (Daily Checklist)'), findsOneWidget);

      // Verify Auto-filled Metadata
      expect(find.text('Report & Assignment Details'), findsOneWidget);
      expect(find.textContaining('Submitter'), findsOneWidget);
      expect(find.textContaining('Submission'), findsOneWidget);
      expect(find.textContaining('Operation Date'), findsOneWidget);

      // Verify 11:00 PM Arrears Cutoff Warning Notice
      expect(find.textContaining('Daily reports expire at 11:00 PM'),
          findsOneWidget);
      expect(
          find.textContaining('move to the Arrears Section'), findsOneWidget);

      // Verify Predefined SOP Checkpoints Card
      expect(find.text('Predefined SOP Checkpoints'), findsOneWidget);
      expect(find.text('Add Custom Checkpoint'), findsOneWidget);

      // Verify Bottom Action Buttons
      expect(find.text('Save as Pending'), findsOneWidget);
      expect(find.text('Submit EOD Checklist'), findsOneWidget);
    });

    test('submitTask calls /tasks/1/submit endpoint with task id and payload',
        () async {
      expect(APIEndPoints.submitTask(1), '/tasks/1/submit/');
      expect(APIEndPoints.submitTask('api-task-1'), '/tasks/1/submit/');

      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      final success = await state.submitTask(
        taskId: 'api-task-1',
        skuCount: 120,
        discrepancyFound: false,
        actionsTaken: 'Completed shelf count and reconciled with store stock',
      );

      expect(success, isTrue);
      expect(mockApi.lastSubmittedTaskId, '1');
      expect(mockApi.lastSubmittedTaskPayload, isNotNull);
      expect(mockApi.lastSubmittedTaskPayload!['sku_count'], 120);
      expect(mockApi.lastSubmittedTaskPayload!['discrepancy_found'], false);
      expect(mockApi.lastSubmittedTaskPayload!['details'],
          contains('Completed shelf count'));
      expect(mockApi.lastSubmittedTaskPayload!['files'], isA<List>());
    });

    test(
        'submitTask sends exact details and files payload matching /tasks/:id/submit/ spec',
        () async {
      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      final success = await state.submitTask(
        taskId: 'api-task-12',
        details:
            'Task completed successfully. All items organized and labeled.',
        files: ['/media/task1_photo1.jpg', '/media/task1_photo2.jpg'],
      );

      expect(success, isTrue);
      expect(mockApi.lastSubmittedTaskId, '12');
      expect(mockApi.lastSubmittedTaskPayload!['details'],
          'Task completed successfully. All items organized and labeled.');
      expect(mockApi.lastSubmittedTaskPayload!['files'],
          ['/media/task1_photo1.jpg', '/media/task1_photo2.jpg']);
    });

    test(
        'deleteTask calls DELETE /tasks/:id/ endpoint and removes task from state',
        () async {
      expect(APIEndPoints.deleteTask(12), '/tasks/12/');
      expect(APIEndPoints.deleteTask('api-task-12'), '/tasks/12/');

      final mockApi = MockTestApiService();
      final state = AppState(apiService: mockApi);

      // Add a test task to state
      final testTask = TaskItem(
        id: 'api-task-99',
        rawId: 99,
        title: 'Task To Delete',
        time: '10:00 AM',
        priority: TaskPriority.low,
        description: 'To be removed',
      );
      state.addNewTask(testTask);
      expect(state.allTasks.any((t) => t.id == 'api-task-99'), isTrue);

      final success = await state.deleteTask('api-task-99');
      expect(success, isTrue);
      expect(mockApi.lastDeletedTaskId, '99');
      expect(state.allTasks.any((t) => t.id == 'api-task-99'), isFalse);
    });
  });

  group('General Manager (GM) Enterprise Flow & Dio API Tests', () {
    test('GmColors defines enterprise specifications correctly', () {
      expect(GmColors.background, const Color(0xFFF5F7FB));
      expect(GmColors.primaryNavy, const Color(0xFF173B68));
      expect(GmColors.secondaryBlue, const Color(0xFF2878D0));
    });

    test(
        'GmRepository uses API only and throws on failure without dummy fallback',
        () async {
      final repo = GmRepository();
      await expectLater(repo.fetchDashboardSummary(), throwsException);
      await expectLater(repo.fetchBranches(), throwsException);
      await expectLater(repo.fetchDepartments(), throwsException);
    });

    test('AppState GM flow updates state from API and supports level filtering',
        () async {
      final state = AppState(gmRepository: MockGmRepository());
      expect(state.gmLevelFilter, 'All');

      state.setGmLevelFilter('High-Level');
      expect(state.gmLevelFilter, 'High-Level');

      state.setGmLevelFilter('Mid-Level');
      expect(state.gmLevelFilter, 'Mid-Level');

      final created = await state.createGmTaskWithApi(
        title: 'Emergency Stock Audit',
        details: 'Audit fresh inventory before peak hour',
        branch: 'DayFresh API Branch 1',
        department: 'Inventory & Warehouse',
        executionLevel: 'High-Level',
        assignedTo: 'Store Manager',
        targetExecutionDate: DateTime.now().add(const Duration(hours: 2)),
        deadline: DateTime.now().add(const Duration(hours: 6)),
      );
      expect(created, isTrue);

      final latestTask = state.allTasks.first;
      expect(latestTask.title, 'Emergency Stock Audit');
      expect(latestTask.executionLevel, 'Mid-Level');
    });

    testWidgets(
        'GmDashboardScreen renders with API data and shows error view when API fails',
        (WidgetTester tester) async {
      final state = AppState(gmRepository: MockGmRepository());

      await tester.pumpWidget(
        MaterialApp(
          home: GmDashboardScreen(
            state: state,
            onOpenDrawer: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify header branding
      expect(find.text('GM HQ'), findsOneWidget);
      expect(find.text('Executive Operations Portal'), findsOneWidget);

      // Verify KPI Scope cards
      expect(find.text('Overall Overview'), findsOneWidget);
      expect(find.text('Regional Branches'), findsOneWidget);
      expect(find.text('SOP Departments'), findsOneWidget);
      expect(find.text('Staff on Duty'), findsOneWidget);
      expect(find.text('Compliance Rate'), findsOneWidget);

      // Verify Task Pipeline
      expect(find.text('Operational Task Pipeline'), findsOneWidget);
      expect(find.text('Pending'), findsWidgets);

      // Verify Level Filter Chips
      expect(find.text('All'), findsWidgets);
      expect(find.text('High-Level'), findsWidgets);
      expect(find.text('Mid-Level'), findsWidgets);
      expect(find.text('Lower-Level'), findsWidgets);

      // Verify Create Task (Quick action pill and FAB)
      expect(find.text('Create Task'), findsWidgets);
    });

    testWidgets(
        'GmDashboardScreen shows error view when API fails without dummy fallback',
        (WidgetTester tester) async {
      final failingState =
          AppState(gmRepository: MockGmRepository(shouldFail: true));
      await tester.pumpWidget(
        MaterialApp(
          home: GmDashboardScreen(
            key: const ValueKey('failing-gm-dash'),
            state: failingState,
            onOpenDrawer: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dashboard Sync Failed'), findsOneWidget);
    });
  });

  group('Store Manager (SM / DM) Enterprise Flow & Dio API Integration Tests', () {
    test('SmRepository uses API only and throws on dashboard failure without dummy fallback',
        () async {
      final repo = SmRepository();
      await expectLater(repo.fetchDashboardSummary(), throwsException);

      final staff = await repo.fetchBranchStaff();
      expect(staff, isEmpty);

      final arrears = await repo.fetchArrearsList();
      expect(arrears, isEmpty);
    });

    test(
        'AppState SM/DM reactive flow manages state, delegation, and override requests from API',
        () async {
      final state = AppState(smRepository: _MockSmApiRepo());
      state.switchUserRole(UserRole.storeManager);
      expect(state.isLoadingSmDashboard, isFalse);
      expect(state.smDashboardData, isNull);

      // Trigger SM/DM dashboard sync
      await state.refreshSmDashboard();
      expect(state.isLoadingSmDashboard, isFalse);
      expect(state.smDashboardData, isNotNull);
      expect(state.smStaffList, isNotEmpty);
      expect(state.smStaffList.first['visible_password'], 'TempPass@123');
      expect(state.smArrearsList, isNotEmpty);

      // Test task delegation by Store Manager / DM
      final delegated = await state.delegateTaskBySmWithApi(
        title: 'Morning Produce Aisle Facing',
        details: 'Front all fruits and mist vegetable crates',
        branch: 'Branch 1',
        department: 'Store Management',
        executionLevel: 'Lower-Level',
        assignedTo: 'Dept Staff',
        assigneeId: 25,
        targetExecutionDate: DateTime.now().add(const Duration(hours: 1)),
        deadline: DateTime.now().add(const Duration(hours: 4)),
      );

      expect(delegated, isTrue);
      final delegatedTask = state.allTasks.first;
      expect(delegatedTask.title, 'Morning Produce Aisle Facing');
      expect(delegatedTask.assignedBy, contains('DM'));

      // Test arrears override request
      final overrideSuccess = await state.requestArrearsOverrideWithApi(
        arrearsId: '101',
        reason: 'Network outage during biometric sync',
      );
      expect(overrideSuccess, isTrue);
    });

    testWidgets(
        'SmHubScreen renders with Navy Blue theme, 1:00 PM hardlock rule, and tabs',
        (WidgetTester tester) async {
      final state = AppState(smRepository: _MockSmApiRepo());
      state.switchUserRole(UserRole.storeManager);

      await tester.pumpWidget(
        MaterialApp(
          home: SmHubScreen(
            state: state,
            onOpenDrawer: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify header branding
      expect(find.text('SM HQ'), findsOneWidget);

      // Verify 1:00 PM Hardlock Notice Banner
      expect(find.textContaining('1:00 PM Next-Day Hardlock Policy'),
          findsOneWidget);
      expect(find.textContaining('Arrears (Hardlocked)'), findsOneWidget);

      // Verify Quick Navigation Strip
      expect(find.text('Section Displays'), findsOneWidget);
      expect(find.text('Section Registers'), findsOneWidget);
      expect(find.text('1 Team'), findsOneWidget);

      // Verify Module Tabs
      expect(find.text('Tasks (A)'), findsOneWidget);
      expect(find.text('EOD Reports (B)'), findsOneWidget);
      expect(find.text('Audit & Review'), findsOneWidget);

      // Verify Floating Action Button
      expect(find.text('Delegate Task'), findsOneWidget);
    });

    testWidgets('SmHubScreen displays Store Sync Failed when API fails without fallback',
        (WidgetTester tester) async {
      final failingState = AppState(smRepository: _MockSmApiRepo(shouldFail: true));
      failingState.switchUserRole(UserRole.storeManager);

      await tester.pumpWidget(
        MaterialApp(
          home: SmHubScreen(
            key: const ValueKey('failing-sm-hub'),
            state: failingState,
            onOpenDrawer: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Store Sync Failed'), findsOneWidget);
    });

    test('TaskItem parses POST /tasks/ response schema accurately', () {
      final jsonResponse = {
        "id": 12,
        "branch": 1,
        "branch_name": "Uttar Pradesh Branch",
        "branch_code": "UT001",
        "department": 1,
        "department_name": "Inventory",
        "name": "Audit Inventory Section",
        "details": "Conduct full inventory audit and report discrepancies",
        "target_date": "2024-01-20",
        "deadline": "2024-01-20T23:30:00+05:30",
        "level": "mid_level",
        "status": "pending",
        "created_by": 16,
        "created_by_name": "aslam",
        "assignments": [],
        "assigned_to_name": null,
        "created_at": "2026-11-11T11:33:29.885813+05:30"
      };

      final task = TaskItem.fromApiJson(jsonResponse);

      expect(task.rawId, 12);
      expect(task.id, 'api-task-12');
      expect(task.title, 'Audit Inventory Section');
      expect(task.description,
          'Conduct full inventory audit and report discrepancies');
      expect(task.branch, 'Uttar Pradesh Branch');
      expect(task.branchCode, 'UT001');
      expect(task.branchId, 1);
      expect(task.department, 'Inventory');
      expect(task.departmentId, 1);
      expect(task.status, TaskStatus.pending);
      expect(task.executionLevel, 'Mid-Level');
      expect(task.assignedBy, contains('aslam'));
    });

    test(
        'AppState resolves branch and department IDs from API master data for POST /tasks/',
        () async {
      final state = AppState(gmRepository: _CustomMasterGmRepo());
      await state.refreshGmDashboard();
      await Future<void>.delayed(Duration.zero);

      expect(state.resolveBranchId('Uttar Pradesh Branch'), 1);
      expect(state.resolveBranchId('kerala Branch'), 2);
      expect(state.resolveDepartmentId('Inventory'), 1);
      expect(state.resolveDepartmentId('Store'), 2);
      expect(state.resolveDepartmentId('Sales and Operations'), 3);
    });

    test(
        'DashboardSummaryModel parses GET /dashboard/summary/ response schema accurately',
        () {
      final jsonResponse = {
        "overall_overview": {
          "regional_branches": {"count": 1, "status": "Active"},
          "sop_departments": {"count": 0, "status": "Needs Attention"},
          "staff_on_duty": {"count": 8, "status": "Roster"},
          "compliance_rate": {"percentage": 50, "status": "At Risk"}
        },
        "operational_task_pipeline": {
          "total": 13,
          "pending": 8,
          "in_progress": 0,
          "completed": 5,
          "overdue": 0
        },
        "delegated_tasks_pipeline": {"total": 2}
      };

      final summary = DashboardSummaryModel.fromJson(jsonResponse);

      expect(summary.overallOverview.regionalBranches.count, 1);
      expect(summary.overallOverview.regionalBranches.status, 'Active');
      expect(summary.overallOverview.sopDepartments.count, 0);
      expect(summary.overallOverview.sopDepartments.status, 'Needs Attention');
      expect(summary.overallOverview.staffOnDuty.count, 8);
      expect(summary.overallOverview.staffOnDuty.status, 'Roster');
      expect(summary.overallOverview.complianceRate.percentage, 50);
      expect(summary.overallOverview.complianceRate.status, 'At Risk');

      expect(summary.operationalTaskPipeline.total, 13);
      expect(summary.operationalTaskPipeline.pending, 8);
      expect(summary.operationalTaskPipeline.inProgress, 0);
      expect(summary.operationalTaskPipeline.completed, 5);
      expect(summary.operationalTaskPipeline.overdue, 0);

      expect(summary.delegatedTasksPipeline.total, 2);
    });

    test('Monitoring API Endpoints format correct query parameters', () {
      expect(
          APIEndPoints.monitoringDepartmentSop, '/monitoring/department-sop/');
      expect(APIEndPoints.monitoringBranchOverview,
          '/monitoring/branch-overview/');

      expect(APIEndPoints.monitoringDailyOperations(),
          '/monitoring/daily-operations/');
      expect(APIEndPoints.monitoringDailyOperations(branch: 1),
          '/monitoring/daily-operations/?branch=1');
      expect(APIEndPoints.monitoringDailyOperations(status: 'completed'),
          '/monitoring/daily-operations/?status=completed');
      expect(
          APIEndPoints.monitoringDailyOperations(branch: 2, status: 'pending'),
          '/monitoring/daily-operations/?branch=2&status=pending');

      expect(APIEndPoints.monitoringSectionArrangement(),
          '/monitoring/section-arrangement/');
      expect(APIEndPoints.monitoringSectionArrangement(branch: 1),
          '/monitoring/section-arrangement/?branch=1');
      expect(APIEndPoints.monitoringSectionArrangement(status: 'submitted'),
          '/monitoring/section-arrangement/?status=submitted');

      expect(APIEndPoints.monitoringSectionRegisters(),
          '/monitoring/section-registers/');
      expect(APIEndPoints.monitoringSectionRegisters(branch: 1),
          '/monitoring/section-registers/?branch=1');
      expect(APIEndPoints.monitoringSectionRegisters(registerType: 1),
          '/monitoring/section-registers/?register_type=1');
    });

    test('GmBranchInfo parses Postman monitoring/branch-overview/ schema', () {
      final json = {
        "id": 1,
        "code": "DF-MAIN",
        "name": "DayFresh Hypermarket #104 - City Center",
        "location": "DayFresh Hypermarket #104 - City Center",
        "status": "94% COMPLIANT",
        "compliance_percentage": 94.0,
        "store_manager": "Marcus Vance",
        "departments": 9,
        "staff_members": 42,
        "tasks_summary": {"pending": 4, "completed": 18, "overdue": 1}
      };

      final branch = GmBranchInfo.fromApiJson(json);
      expect(branch.numericId, 1);
      expect(branch.branchCode, 'DF-MAIN');
      expect(branch.name, contains('City Center'));
      expect(branch.managerName, 'Marcus Vance');
      expect(branch.departmentCount, 9);
      expect(branch.staffCount, 42);
      expect(branch.complianceRate, 0.94);
      expect(branch.pendingTasks, 4);
      expect(branch.completedTasks, 18);
      expect(branch.overdueTasks, 1);
    });

    test('GmDepartmentInfo parses Postman monitoring/department-sop/ schema',
        () {
      final json = {
        "id": 1,
        "name": "Fresh Produce",
        "group": "inventory",
        "performance": "100% TOP PERFORMANCE",
        "performance_percentage": 100.0,
        "department_manager": "Maria Santos (+91 98451 11001)",
        "checklist_submission": "Completed",
        "section_arrangement": "On-Time (09:30 AM)",
        "section_registers": "Submitted (2 Registers)",
        "tasks_summary": {
          "assigned": 6,
          "pending": 1,
          "completed": 4,
          "overdue": 0
        }
      };

      final dept = GmDepartmentInfo.fromApiJson(json);
      expect(dept.name, 'Fresh Produce');
      expect(dept.managerName, 'Maria Santos');
      expect(dept.managerPhone, '+91 98451 11001');
      expect(dept.checklistStatus, 'Completed');
      expect(dept.sectionArrangementStatus, contains('09:30 AM'));
      expect(dept.sectionRegisterStatus, contains('2 Registers'));
      expect(dept.performanceScore, 1.0);
      expect(dept.assignedTasks, 6);
      expect(dept.pendingTasks, 1);
      expect(dept.completedTasks, 4);
      expect(dept.overdueTasks, 0);
    });

    test(
        'GmDailyReportSubmissionItem parses Postman monitoring/daily-operations/ schema',
        () {
      final json = {
        "id": 1,
        "module": "1-7",
        "report_title": "Fresh Produce Daily Report",
        "entity": "DF-MAIN - DayFresh Main Store",
        "submitter": "Maria Santos (Dept Manager)",
        "submission_date": "May 15, 2024",
        "submission_time": "12:30 PM",
        "submission_status": "ON-TIME SUBMISSION (12:30 PM)",
        "answers_count": 15,
        "action": "Inspect Responses"
      };

      final report = GmDailyReportSubmissionItem.fromApiJson(json);
      expect(report.id, 'rep-1');
      expect(report.reportTitle, 'Fresh Produce Daily Report');
      expect(report.moduleCode, 'Module 1-7');
      expect(report.submitter, contains('Maria Santos'));
      expect(report.status, contains('ON-TIME'));
      expect(report.answersCount, 15);
      expect(report.action, 'Inspect Responses');
    });

    test(
        'GmSectionDisplayItem parses Postman monitoring/section-arrangement/ schema',
        () {
      final json = {
        "id": 1,
        "department": "Fresh Produce",
        "status": "SUBMITTED ON-TIME",
        "task": "Section Arrangement (Fresh Produce)",
        "location": "DF-MAIN - DayFresh Main Store",
        "lead": "Maria Santos (Dept Manager)",
        "timestamp": "May 15, 2024 09:30 AM (SUBMITTED ON-TIME)",
        "description":
            "Morning section arrangement for Fresh Produce completed.",
        "photos_count": 2
      };

      final item = GmSectionDisplayItem.fromApiJson(json);
      expect(item.id, 'disp-1');
      expect(item.department, 'Fresh Produce');
      expect(item.status, 'SUBMITTED ON-TIME');
      expect(item.submitterName, contains('Maria Santos'));
      expect(item.photosCount, 2);
    });

    test(
        'GmRegisterSubmissionItem parses Postman monitoring/section-registers/ schema',
        () {
      final json = {
        "id": 1,
        "register_name": "Wastage Register",
        "status": "VERIFIED",
        "location": "DF-MAIN - DayFresh Main Store, Fresh Produce",
        "logged_by": "Juan Dela Cruz (Store Ops)",
        "logged_date": "May 15, 2024",
        "logged_time": "09:15 AM",
        "description": "Wastage Register entry logged for Fresh Produce.",
        "documents_count": 1,
        "action": "Inspect"
      };

      final reg = GmRegisterSubmissionItem.fromApiJson(json);
      expect(reg.id, 'reg-1');
      expect(reg.registerTypeName, 'Wastage Register');
      expect(reg.status, 'VERIFIED');
      expect(reg.submitterName, contains('Juan Dela Cruz'));
      expect(reg.documentsCount, 1);
    });

    test(
        'AppState operations monitoring methods use API only without dummy defaults',
        () async {
      final state = AppState(gmRepository: MockGmRepository());
      expect(state.isLoadingBranches, isFalse);
      expect(state.isLoadingDepartments, isFalse);
      expect(state.branches, isEmpty);
      expect(state.departments, isEmpty);

      await state.refreshGmMonitoringBranches();
      expect(state.isLoadingBranches, isFalse);
      expect(state.branches, isNotEmpty);

      await state.refreshGmMonitoringDepartments();
      expect(state.isLoadingDepartments, isFalse);
      expect(state.departments, isNotEmpty);

      final dailyReports = await state.loadGmDailyReports(branch: 1);
      expect(dailyReports, isA<List<GmDailyReportSubmissionItem>>());

      final sectionArr =
          await state.loadGmSectionArrangements(status: 'submitted');
      expect(sectionArr, isA<List<GmSectionDisplayItem>>());

      final sectionReg = await state.loadGmSectionRegisters(registerType: 1);
      expect(sectionReg, isA<List<GmRegisterSubmissionItem>>());

      final failingState =
          AppState(gmRepository: MockGmRepository(shouldFail: true));
      await failingState.refreshGmMonitoringBranches();
      await failingState.refreshGmMonitoringDepartments();
      expect(failingState.branches, isEmpty);
      expect(failingState.departments, isEmpty);
      expect(failingState.branchesError, isNotNull);
      expect(failingState.departmentsError, isNotNull);
    });
  });
}
