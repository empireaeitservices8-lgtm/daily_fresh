import 'package:flutter_test/flutter_test.dart';
import 'package:dayfresh_app/api_endpoints/api_endpoints.dart';
import 'package:dayfresh_app/models/task_model.dart';
import 'package:dayfresh_app/models/user_model.dart';
import 'package:dayfresh_app/providers/app_state.dart';
import 'package:dayfresh_app/services/staff_api_service.dart';

class _MockStaffFullFlowApi implements StaffApiService {
  final List<String> calledOps = [];
  Map<String, dynamic>? lastChecklistSubmitPayload;
  Map<String, dynamic>? lastRegisterPayload;
  List<String>? lastArrangementDepts;
  String? lastProofDetails;

  @override
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    calledOps.add('changePassword:$oldPassword->$newPassword');
    return true;
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffDashboard() async {
    calledOps.add('fetchStaffDashboard');
    return {
      'profile': {
        'name': 'Rohan Supervisor',
        'username': 'rohan_sup',
        'role': 'supervisor',
        'branch': 'Kozhikode Store',
        'department': 'Produce',
      },
      'daily_checklist_overview': {
        'total': 4,
        'completed': {'count': 2, 'percentage': 50.0},
        'pending': {'count': 1, 'percentage': 25.0},
        'arrears': {'count': 1, 'percentage': 25.0},
      },
      'checklist_breakup': {
        'completed': {'count': 2, 'percentage': 50.0},
        'pending': {'count': 1, 'percentage': 25.0},
        'arrears': {'count': 1, 'percentage': 25.0},
      },
      'today_status': {'completed': 2, 'pending': 1},
      'store_department_sections': {
        'total': 1,
        'sections': [
          {
            'section_id': 'SEC-01',
            'name': 'Fresh Produce',
            'supervisor': 'Rohan Supervisor',
            'audit_score': 96,
          },
        ],
      },
      'section_registers': {'submitted': 1},
      'tasks': {'pending': 2, 'completed': 3},
    };
  }

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary() async {
    calledOps.add('fetchDashboardSummary');
    return {'status': 'ok'};
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffDisplayUpdates() async {
    calledOps.add('fetchStaffDisplayUpdates');
    return {
      'sections': [
        {
          'section_id': 'SEC-01',
          'name': 'Fresh Produce',
          'supervisor': 'Rohan Supervisor',
          'audit_score': 98,
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffDailyOperations() async {
    calledOps.add('fetchStaffDailyOperations');
    return {'completed': 2, 'pending': 1};
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffArrearsReport() async {
    calledOps.add('fetchStaffArrearsReport');
    return {'total_arrears': 1, 'longest_overdue': '1h 15m'};
  }

  @override
  Future<List<TaskItem>> fetchTasks({String? status, String? level}) async {
    calledOps.add('fetchTasks:${status ?? 'all'}');
    return [];
  }

  @override
  Future<List<TaskItem>> fetchPendingTasks() async {
    calledOps.add('fetchPendingTasks');
    return [];
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffTaskSubmission(dynamic taskId) async {
    calledOps.add('fetchStaffTaskSubmission:$taskId');
    return {'sku_count_checked': 85, 'discrepancy_found': false};
  }

  @override
  Future<bool> submitTaskProof({
    required String taskId,
    required String details,
    List<String> files = const [],
  }) async {
    calledOps.add('submitTaskProof:$taskId');
    lastProofDetails = details;
    return true;
  }

  @override
  Future<Map<String, dynamic>?> fetchStaffChecklist() async {
    calledOps.add('fetchStaffChecklist');
    return null;
  }

  @override
  Future<Map<String, dynamic>?> createTodayStaffChecklist() async {
    calledOps.add('createTodayStaffChecklist');
    return {'id': 42, 'status': 'pending'};
  }

  @override
  Future<Map<String, dynamic>?> fetchChecklistTemplate() async {
    calledOps.add('fetchChecklistTemplate');
    return {
      'id': 7,
      'questions': [
        {'id': 101, 'question': 'Chiller temp below 4C'},
      ],
    };
  }

  @override
  Future<List<Map<String, dynamic>>> fetchChecklists({
    String tab = 'pending',
    String? date,
  }) async {
    calledOps.add('fetchChecklists:$tab');
    return [
      {'id': 42, 'status': tab, 'department_name': 'Produce'},
    ];
  }

  @override
  Future<bool> submitChecklist({
    required String checklistId,
    required Map<String, dynamic> data,
  }) async {
    calledOps.add('submitChecklist:$checklistId');
    lastChecklistSubmitPayload = data;
    return true;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchSectionArrangements({
    int branch = 1,
    String? date,
  }) async {
    calledOps.add('fetchSectionArrangements');
    return [
      {'id': 11, 'departments': ['Fresh Produce']},
    ];
  }

  @override
  Future<Map<String, dynamic>?> createSectionArrangement({
    required dynamic branchId,
    required String date,
    required List<String> departments,
    List<String> imagePaths = const [],
  }) async {
    calledOps.add('createSectionArrangement:$branchId');
    lastArrangementDepts = departments;
    return {'id': 11};
  }

  @override
  Future<bool> uploadSectionArrangementImages({
    required dynamic arrangementId,
    required List<String> imagePaths,
  }) async {
    calledOps.add('uploadSectionArrangementImages:$arrangementId');
    return true;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterTypes() async {
    calledOps.add('fetchRegisterTypes');
    return [
      {'id': 3, 'name': 'Wastage Register'},
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterSubmissions() async {
    calledOps.add('fetchRegisterSubmissions');
    return [
      {'id': 21, 'register_type': 3},
    ];
  }

  @override
  Future<Map<String, dynamic>?> createRegisterSubmission({
    required Map<String, dynamic> data,
  }) async {
    calledOps.add('createRegisterSubmission');
    lastRegisterPayload = data;
    return {'id': 21};
  }

  @override
  Future<bool> uploadRegisterImages({
    required dynamic registerSubmissionId,
    required List<String> filePaths,
  }) async {
    calledOps.add('uploadRegisterImages:$registerSubmissionId');
    return true;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications({String? category}) async {
    calledOps.add('fetchNotifications:${category ?? 'all'}');
    return [
      {'id': 501, 'title': 'Task Forwarded', 'is_read': false},
    ];
  }

  @override
  Future<bool> markNotificationAsRead(String id) async {
    calledOps.add('markNotificationAsRead:$id');
    return true;
  }

  @override
  Future<bool> markAllNotificationsRead() async {
    calledOps.add('markAllNotificationsRead');
    return true;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyBranches() async {
    calledOps.add('fetchMyBranches');
    return [
      {'id': 2, 'name': 'Kozhikode Store'},
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyDepartments() async {
    calledOps.add('fetchMyDepartments');
    return [
      {'id': 4, 'name': 'Produce'},
    ];
  }

  @override
  Future<Map<String, dynamic>?> fetchOwnUserRecord(int userId) async {
    calledOps.add('fetchOwnUserRecord:$userId');
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('StoreAutoPilot - Staff (LS / ASM / Supervisor) Full API Flow Tests',
      () {
    test('All 6 Postman sections endpoint constants match specification', () {
      // 01. Auth & Profile
      expect(APIEndPoints.login, '/auth/login/');
      expect(APIEndPoints.me, '/auth/me/');
      expect(APIEndPoints.changePassword, '/auth/change-password/');

      // 02. Staff Personal Dashboard & Operations
      expect(APIEndPoints.staffDashboard, '/staff/dashboard/');
      expect(APIEndPoints.dashboardSummary, '/dashboard/summary/');
      expect(APIEndPoints.staffDisplayUpdates, '/staff/display-updates/');
      expect(APIEndPoints.staffDailyOperations, '/staff/daily-operations/');
      expect(APIEndPoints.staffArrearsReport, '/staff/arrears-report/');

      // 03. Assigned Tasks & Submission Flow
      expect(APIEndPoints.tasksPendingQueue, '/tasks/pending/');
      expect(APIEndPoints.inProgressTasks, '/tasks/?status=in_progress');
      expect(APIEndPoints.submitTask(9), '/tasks/9/submit/');
      expect(APIEndPoints.staffTaskSubmission(9), '/staff/task-submission/9/');

      // 04. Daily SOP Checklists
      expect(APIEndPoints.staffChecklist, '/staff/checklist/');
      expect(APIEndPoints.checklistTemplate, '/checklists/template/');
      expect(APIEndPoints.checklistsByTab('pending'), '/checklists/?tab=pending');
      expect(APIEndPoints.submitChecklist(42), '/checklists/42/submit/');

      // 05. Section Arrangements & Registers
      expect(APIEndPoints.sectionArrangements, '/section-arrangements/');
      expect(APIEndPoints.uploadSectionArrangement, '/sections/arrangement/');
      expect(
        APIEndPoints.uploadSectionArrangementImages(11),
        '/section-arrangements/11/upload_images/',
      );
      expect(APIEndPoints.registerTypes, '/register-types/');
      expect(APIEndPoints.registerSubmissions, '/register-submissions/');
      expect(APIEndPoints.uploadRegister, '/registers/upload/');
      expect(
        APIEndPoints.uploadRegisterImages(21),
        '/register-submissions/21/upload_images/',
      );

      // 06. Notifications & Master Context
      expect(APIEndPoints.notifications, '/notifications/');
      expect(APIEndPoints.markNotificationRead(501),
          '/notifications/501/mark_read/');
      expect(APIEndPoints.markAllNotificationsRead,
          '/notifications/mark_all_read/');
      expect(APIEndPoints.branches, '/branches/');
      expect(APIEndPoints.departments, '/departments/');
      expect(APIEndPoints.userDetail(16), '/users/16/');
    });

    test('UserModel.fromApi maps staff / asm / supervisor to UserRole.staff',
        () {
      for (final r in ['staff', 'asm', 'supervisor']) {
        final user = UserModel.fromApi({
          'id': 33,
          'username': 'rohan_$r',
          'first_name': 'Rohan',
          'last_name': 'Nair',
          'role': r,
          'branch_id': 2,
          'branch_name': 'Kozhikode Store',
          'department_id': 4,
          'department_name': 'Produce',
        });
        expect(user.isStaff, isTrue);
        expect(user.isStoreManager, isFalse);
        expect(user.isGeneralManager, isFalse);
        expect(user.branchId, 2);
        expect(user.departmentId, 4);
      }
    });

    test('AppState executes full Staff API workflow end-to-end', () async {
      final mockApi = _MockStaffFullFlowApi();
      final state = AppState(apiService: mockApi);
      final staffUser = UserModel.fromApi({
        'id': 33,
        'username': 'rohan_sup',
        'role': 'supervisor',
        'branch_id': 2,
        'branch_name': 'Kozhikode Store',
        'department_id': 4,
        'department_name': 'Produce',
      });
      await state.proceedWithAuthenticatedUser(staffUser);
      await state.loadStaffAllApis();

      // 01 & 06: Change Password & Master Context
      expect(
        await state.changePasswordWithApi(
            oldPassword: 'old', newPassword: 'new'),
        isTrue,
      );
      expect(state.staffBranches.length, 1);
      expect(state.staffDepartments.length, 1);

      // 02: Personal Dashboard & Operations
      expect(state.staffDashboardData, isNotNull);
      expect(state.staffDisplayUpdates, isNotNull);
      expect(state.staffDailyOperations, isNotNull);
      expect(state.staffArrearsReport, isNotNull);

      // 03: Task Proof & Submission Inspection
      final subDetail = await state.loadStaffTaskSubmissionDetail(9);
      expect(subDetail?['sku_count_checked'], 85);
      final proofOk = await state.submitTaskProofWithApi(
        taskId: 'api-task-9',
        details: 'Verified all items',
      );
      expect(proofOk, isTrue);
      expect(mockApi.lastProofDetails, 'Verified all items');

      // 04: Create & Submit Checklist
      final createdChk = await state.createTodayChecklistWithApi();
      expect(createdChk?['id'], 42);
      expect(state.staffChecklistTemplate?['id'], 7);
      final chkOk = await state.submitChecklistWithApi(
        checklistId: '42',
        data: {
          'instance': '42',
          'operation_date': '2026-12-03',
          'answers': [
            {'question': '101', 'value': 'yes', 'is_critical_fail': false},
          ],
        },
      );
      expect(chkOk, isTrue);
      expect(mockApi.lastChecklistSubmitPayload?['instance'], '42');

      // 05: Section Arrangement & Register Submission
      final arrOk = await state.submitDisplayArrangementWithApi(
        departments: ['Fresh Produce'],
        imagePaths: ['/tmp/display.jpg'],
        date: '2026-12-03',
      );
      expect(arrOk, isTrue);
      expect(mockApi.lastArrangementDepts, ['Fresh Produce']);
      expect(
          mockApi.calledOps.contains('uploadSectionArrangementImages:11'), true);

      final regOk = await state.submitRegisterWithApi(
        registerTypeId: 3,
        summaryNumbers: {'total_entries': 8, 'variance_value': 0},
        filePaths: ['/tmp/reg.pdf'],
        date: '2026-12-03',
      );
      expect(regOk, isTrue);
      expect(mockApi.lastRegisterPayload?['register_type'], '3');
      expect(mockApi.calledOps.contains('uploadRegisterImages:21'), true);

      // 06: Staff Notifications
      expect(state.gmNotifications.length, 1);
      expect(await state.markNotificationReadWithApi(501), isTrue);
      expect(state.unreadNotifications, 0);
      expect(await state.markAllNotificationsReadWithApi(), isTrue);
    });
  });
}
