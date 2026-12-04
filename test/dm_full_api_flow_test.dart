import 'package:flutter_test/flutter_test.dart';
import 'package:dayfresh_app/api_endpoints/api_endpoints.dart';
import 'package:dayfresh_app/models/task_model.dart';
import 'package:dayfresh_app/models/user_model.dart';
import 'package:dayfresh_app/providers/app_state.dart';
import 'package:dayfresh_app/repositories/sm_repository.dart';

class FakeDmRepository extends SmRepository {
  Map<String, dynamic>? lastCreatedTaskPayload;
  Map<String, dynamic>? lastCreatedUserPayload;
  String? lastAcknowledgedTaskId;
  dynamic lastAcknowledgedAssignee;
  String? lastClosedTaskId;
  String? lastClosureNote;
  List<TaskItem> seededTasks = [];

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary() async => {
        'overall_overview': {
          'regional_branches': {'count': 1, 'status': 'Active'},
          'sop_departments': {'count': 1, 'status': 'Optimal'},
          'staff_on_duty': {'count': 5, 'status': 'Roster'},
          'compliance_rate': {'percentage': 88.0, 'status': 'On Track'},
        },
        'operational_task_pipeline': {
          'total': 6,
          'pending': 2,
          'in_progress': 1,
          'completed': 3,
          'overdue': 0,
        },
      };

  @override
  Future<List<Map<String, dynamic>>> fetchBranchStaff({
    int? branchId,
    int? departmentId,
  }) async =>
      [
        {
          'id': 31,
          'username': 'dept_staff_01',
          'first_name': 'Dept',
          'last_name': 'Staff',
          'role': 'staff',
          'branch': branchId ?? 1,
          'department': departmentId ?? 4,
          'department_name': 'Fresh Produce',
          'visible_password': 'TempPass@123',
        },
      ];

  @override
  Future<Map<String, dynamic>?> createStaffUser(Map<String, dynamic> userData) async {
    lastCreatedUserPayload = userData;
    return {
      'id': 32,
      ...userData,
      'visible_password': userData['password'],
    };
  }

  @override
  Future<List<Map<String, dynamic>>> fetchArrearsList() async => [];

  @override
  Future<List<TaskItem>> fetchBranchTasks({
    String? status,
    String? level,
    String? scope,
  }) async =>
      List.from(seededTasks);

  @override
  Future<Map<String, dynamic>> delegateTask(Map<String, dynamic> data) async {
    lastCreatedTaskPayload = data;
    if (data['branch'] == 'all') {
      return {
        'tasks': [
          {
            'id': 701,
            'name': data['name'],
            'details': data['details'],
            'level': data['level'],
            'status': 'pending',
            'branch': 1,
            'department': data['department'],
          },
          {
            'id': 702,
            'name': data['name'],
            'details': data['details'],
            'level': data['level'],
            'status': 'pending',
            'branch': 2,
            'department': data['department'],
          },
        ],
      };
    }
    return {
      'id': 700,
      'name': data['name'],
      'details': data['details'],
      'level': data['level'],
      'status': 'pending',
      'branch': data['branch'],
      'department': data['department'],
      'assigned_to': data['assigned_to'],
      'dm_acknowledged': true,
    };
  }

  @override
  Future<bool> acknowledgeTask({
    required dynamic taskId,
    required dynamic assignedTo,
  }) async {
    lastAcknowledgedTaskId = taskId.toString();
    lastAcknowledgedAssignee = assignedTo;
    return true;
  }

  @override
  Future<TaskItem?> closeTask({
    required dynamic taskId,
    required String closureNote,
  }) async {
    lastClosedTaskId = taskId.toString();
    lastClosureNote = closureNote;
    return TaskItem(
      id: 'api-task-$taskId',
      rawId: int.tryParse(taskId.toString()),
      title: 'Evening Stock Replenishment Check',
      time: '06:00 PM',
      priority: TaskPriority.medium,
      status: TaskStatus.completed,
      description: 'Verified',
      closedBy: 'DM User',
      closureNote: closureNote,
    );
  }
}

void main() {
  group('StoreAutoPilot - DM (Store / Department Manager) Full API Flow Tests', () {
    test('DM endpoint constants match Postman collection spec', () {
      expect(APIEndPoints.storeManagerDashboard, '/store-manager/dashboard/');
      expect(APIEndPoints.storeManagerEodReports, '/store-manager/eod-reports/');
      expect(APIEndPoints.storeManagerAuditReview, '/store-manager/audit-review/');
      expect(APIEndPoints.acknowledgeTask(15), '/tasks/15/acknowledge/');
      expect(APIEndPoints.closeTask(15), '/tasks/15/close/');
      expect(APIEndPoints.users, '/users/');
    });

    test('UserModel.fromApi maps dept_manager (DM) and branch_id / department_id', () {
      final dm = UserModel.fromApi({
        'id': 12,
        'username': 'dm_produce',
        'first_name': 'Nabeel',
        'last_name': 'Khan',
        'role': 'dept_manager',
        'branch_id': 2,
        'branch_name': 'Kerala Branch',
        'department_id': 4,
        'department_name': 'Fresh Produce',
      });

      expect(dm.isStoreManager, isTrue);
      expect(dm.isGeneralManager, isFalse);
      expect(dm.branchId, 2);
      expect(dm.departmentId, 4);
      expect(dm.storeBranch, 'Kerala Branch');
      expect(dm.department, 'Fresh Produce');
      expect(dm.role, 'Store Manager (DM)');
    });

    test('DM creates single & bulk tasks locked to own department, acknowledges & closes', () async {
      final fakeDmRepo = FakeDmRepository();
      final state = AppState(smRepository: fakeDmRepo);
      state.updateCurrentUser(
        const UserModel(
          id: 12,
          name: 'Nabeel Khan',
          username: 'dm_produce',
          phone: '',
          role: 'Store Manager (DM)',
          branchId: 2,
          storeBranch: 'Kerala Branch',
          departmentId: 4,
          department: 'Fresh Produce',
          employeeId: 'DF-DM-12',
          userRole: UserRole.storeManager,
        ),
      );

      // 1. Create Department Task (Single branch + assigned_to)
      final singleOk = await state.delegateTaskBySmWithApi(
        title: 'Evening Stock Replenishment Check',
        details: 'Refill fast-moving SKUs in Section B',
        branch: 'Kerala Branch',
        branchId: 2,
        department: 'All Departments', // Even if passed, DM locks to departmentId 4
        executionLevel: 'Lower-Level',
        assignedTo: 'Dept Staff',
        assigneeId: 31,
        targetExecutionDate: DateTime(2026, 12, 3),
        deadline: DateTime(2026, 12, 4, 18, 0),
      );

      expect(singleOk, isTrue);
      expect(fakeDmRepo.lastCreatedTaskPayload?['branch'], 2);
      expect(fakeDmRepo.lastCreatedTaskPayload?['department'], 4);
      expect(fakeDmRepo.lastCreatedTaskPayload?['level'], 'lower_level');
      expect(fakeDmRepo.lastCreatedTaskPayload?['assigned_to'], 31);

      // 2. Bulk Create Task Across Branches (branch: "all", own department only)
      final bulkOk = await state.delegateTaskBySmWithApi(
        title: 'Department End-of-Day Display Reset',
        details: 'Reset display shelves',
        branch: 'All Branches',
        department: 'Fresh Produce',
        executionLevel: 'Lower-Level',
        assignedTo: 'All Matching Personnel',
        targetExecutionDate: DateTime(2026, 12, 3),
        deadline: DateTime(2026, 12, 4, 18, 0),
      );

      expect(bulkOk, isTrue);
      expect(fakeDmRepo.lastCreatedTaskPayload?['branch'], 'all');
      expect(fakeDmRepo.lastCreatedTaskPayload?['department'], 4);
      expect(fakeDmRepo.lastCreatedTaskPayload?.containsKey('assigned_to'), isFalse);

      // 3. Acknowledge & Forward GM Lower-Level Task to Staff
      fakeDmRepo.seededTasks = [
        TaskItem(
          id: 'api-task-800',
          rawId: 800,
          title: 'GM Morning Audit',
          time: '09:00 AM',
          priority: TaskPriority.low,
          description: 'Audit aisle',
          executionLevel: 'Lower-Level',
          requiresDmAcknowledgement: true,
          dmAcknowledged: false,
        ),
      ];
      await state.refreshSmDashboard();

      final ackOk = await state.acknowledgeTaskWithApi(
        taskId: 'api-task-800',
        assignedToUserId: 31,
        assignedToName: 'Dept Staff',
      );
      expect(ackOk, isTrue);
      expect(fakeDmRepo.lastAcknowledgedTaskId, '800');
      expect(fakeDmRepo.lastAcknowledgedAssignee, 31);
      expect(state.getTaskById('api-task-800')?.dmAcknowledged, isTrue);

      // 4. Close Task as DM
      final closeOk = await state.closeGmTaskWithApi(
        taskId: 'api-task-800',
        closureNote: 'Verified staff submission and closed by Department Manager.',
      );
      expect(closeOk, isTrue);
      expect(fakeDmRepo.lastClosedTaskId, '800');
      expect(
        fakeDmRepo.lastClosureNote,
        'Verified staff submission and closed by Department Manager.',
      );

      // 5. Create Department Staff User
      final createdUser = await state.createDmStaffUserWithApi({
        'username': 'dept_staff_02',
        'password': 'TempPass@123',
        'role': 'staff',
        'branch': 2,
        'department': 4,
      });
      expect(createdUser, isNotNull);
      expect(fakeDmRepo.lastCreatedUserPayload?['department'], 4);
    });
  });
}
