import 'package:flutter_test/flutter_test.dart';
import 'package:dayfresh_app/api_endpoints/api_endpoints.dart';
import 'package:dayfresh_app/models/gm_api_models.dart';
import 'package:dayfresh_app/models/task_model.dart';
import 'package:dayfresh_app/providers/app_state.dart';
import 'package:dayfresh_app/repositories/gm_repository.dart';

class FakeGmRepository extends GmRepository {
  String? lastCreatedEndpoint;
  Map<String, dynamic>? lastCreatedTaskPayload;
  String? lastClosedTaskId;
  String? lastClosureNote;
  String? lastUpdatedTaskId;
  Map<String, dynamic>? lastUpdatePatch;
  bool markedAllReadCalled = false;
  Map<String, dynamic>? lastExportJobPayload;

  @override
  Future<Map<String, dynamic>> fetchDashboardSummary({
    dynamic branch,
    dynamic department,
    String? date,
  }) async =>
      {
        'overall_overview': {
          'regional_branches': {'count': 3, 'status': 'Active'},
          'sop_departments': {'count': 9, 'status': 'Optimal'},
          'staff_on_duty': {'count': 42, 'status': 'Roster'},
          'compliance_rate': {'percentage': 92.5, 'status': 'On Track'},
        },
        'operational_task_pipeline': {
          'total': 20,
          'pending': 6,
          'in_progress': 2,
          'completed': 12,
          'overdue': 0,
        },
      };

  @override
  Future<List<TaskItem>> fetchTasks({
    String? status,
    String? level,
    String? scope,
  }) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> fetchMasterBranches() async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchMasterDepartments() async => [];

  @override
  Future<List<GmAssignableUser>> fetchAssignableUsers({
    dynamic branch,
    dynamic department,
    String? level,
  }) async =>
      [
        const GmAssignableUser(
          id: 42,
          username: 'maria_santos',
          fullName: 'Maria Santos',
          role: 'dept_manager',
          branchId: 1,
          departmentId: 4,
        ),
      ];

  @override
  Future<Map<String, dynamic>> createTask(Map<String, dynamic> taskData) async {
    lastCreatedEndpoint = APIEndPoints.tasks;
    lastCreatedTaskPayload = taskData;
    if (taskData['branch'] == 'all') {
      return {
        'tasks': [
          {
            'id': 201,
            'name': taskData['name'],
            'details': taskData['details'],
            'level': taskData['level'],
            'status': 'pending',
            'branch': 1,
            'department': 1,
          },
          {
            'id': 202,
            'name': taskData['name'],
            'details': taskData['details'],
            'level': taskData['level'],
            'status': 'pending',
            'branch': 2,
            'department': 2,
          },
        ],
      };
    }
    return {
      'id': 101,
      'name': taskData['name'],
      'details': taskData['details'],
      'level': taskData['level'],
      'status': 'pending',
      'branch': taskData['branch'],
      'department': taskData['department'],
      'assigned_to': taskData['assigned_to'],
      'requires_dm_acknowledgement': taskData['level'] == 'lower_level',
      'dm_acknowledged': false,
    };
  }

  @override
  Future<TaskItem?> updateTask(
    dynamic taskId,
    Map<String, dynamic> patchData,
  ) async {
    lastUpdatedTaskId = taskId.toString();
    lastUpdatePatch = patchData;
    return TaskItem(
      id: 'api-task-$taskId',
      rawId: int.tryParse(taskId.toString()),
      title: patchData['name']?.toString() ?? 'Updated Task',
      time: '12:00 PM',
      priority: TaskPriority.high,
      description: patchData['details']?.toString() ?? 'Updated details',
    );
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
      title: 'Monthly Stock Audit Verification',
      time: '12:00 PM',
      priority: TaskPriority.high,
      status: TaskStatus.completed,
      description: 'Audit',
      closedBy: 'GM Admin',
      closedAt: DateTime(2026, 12, 3, 14, 0),
      closureNote: closureNote,
    );
  }

  @override
  Future<bool> markAllNotificationsRead() async {
    markedAllReadCalled = true;
    return true;
  }

  @override
  Future<GmExportJob?> createExportJob(Map<String, dynamic> data) async {
    lastExportJobPayload = data;
    return GmExportJob(
      id: 99,
      format: data['format']?.toString() ?? 'xlsx',
      status: 'pending',
      reports: List<String>.from(data['reports'] as List? ?? const []),
    );
  }
}

void main() {
  group('StoreAutoPilot - GM Full API Flow Tests', () {
    test('All 8 sections of GM Postman collection endpoints match spec', () {
      expect(APIEndPoints.changePassword, '/auth/change-password/');
      expect(APIEndPoints.tenants, '/tenants/');
      expect(APIEndPoints.tenantDetail(1), '/tenants/1/');
      expect(APIEndPoints.branches, '/branches/');
      expect(APIEndPoints.branchDetail(2), '/branches/2/');
      expect(APIEndPoints.departments, '/departments/');
      expect(APIEndPoints.departmentDetail(3), '/departments/3/');
      expect(APIEndPoints.users, '/users/');
      expect(APIEndPoints.userDetail(4), '/users/4/');
      expect(
        APIEndPoints.assignableUsers(branch: 1, department: 2, level: 'lower_level'),
        '/users/assignable_users/?branch=1&department=2&level=lower_level',
      );
      expect(
        APIEndPoints.dashboardSummaryFiltered(branch: 1, date: '2026-12-03'),
        '/dashboard/summary/?branch=1&date=2026-12-03',
      );
      expect(APIEndPoints.operationsHub, '/operations/hub/');
      expect(APIEndPoints.tasksPendingQueue, '/tasks/pending/');
      expect(APIEndPoints.acknowledgeTask(10), '/tasks/10/acknowledge/');
      expect(APIEndPoints.closeTask(10), '/tasks/10/close/');
      expect(APIEndPoints.checklistTemplates, '/checklist-templates/');
      expect(APIEndPoints.publishChecklistTemplate(5), '/checklist-templates/5/publish/');
      expect(APIEndPoints.templateQuestions(templateId: 5), '/template-questions/?template=5');
      expect(APIEndPoints.uploadRegisterImages(7), '/register-submissions/7/upload_images/');
      expect(APIEndPoints.markAllNotificationsRead, '/notifications/mark_all_read/');
      expect(APIEndPoints.reportsComplianceMatrix, '/reports/compliancematrix/');
      expect(APIEndPoints.generateChecklistAnalytics, '/reports/checklist-analytics/generate/');
      expect(APIEndPoints.generateSectionArrangementReport, '/reports/section-arrangement/generate/');
      expect(APIEndPoints.generateRegisterUpdatesReport, '/reports/register-updates/generate/');
      expect(APIEndPoints.generateTaskAnalyticsReport, '/reports/task-analytics/generate/');
      expect(APIEndPoints.generateSopComplianceReport, '/reports/sop-compliance/generate/');
      expect(
        APIEndPoints.reportsExport(
          type: 'checklist',
          format: 'pdf',
          dateFrom: '2026-11-26',
          dateTo: '2026-12-03',
          branch: 1,
        ),
        '/reports/export/?type=checklist&format=pdf&date_from=2026-11-26&date_to=2026-12-03&branch=1',
      );
      expect(APIEndPoints.exportJobs, '/export-jobs/');
      expect(APIEndPoints.exportSchedules, '/export-schedules/');
      expect(APIEndPoints.exportScheduleDetail(8), '/export-schedules/8/');
    });

    test('TaskItem.fromApiJson parses GM task detail variance & closure fields', () {
      final task = TaskItem.fromApiJson({
        'id': 55,
        'name': 'Monthly Stock Audit Verification',
        'details': 'Verify variance',
        'status': 'closed',
        'level': 'mid_level',
        'requires_dm_acknowledgement': false,
        'dm_acknowledged': false,
        'closed_by_name': 'GM Alexander',
        'closed_at': '2026-12-03T10:00:00Z',
        'closure_note': 'Approved and closed by GM.',
        'execution_variance_hours': -2.5,
        'execution_speed_label': 'Ahead of Schedule',
        'submission': {
          'submitted_at': '2026-12-03T08:00:00Z',
          'details': 'Verified all shelves.',
          'files': ['/media/proof.jpg'],
        },
      });

      expect(task.rawId, 55);
      expect(task.status, TaskStatus.completed);
      expect(task.closedBy, 'GM Alexander');
      expect(task.closureNote, 'Approved and closed by GM.');
      expect(task.executionVarianceHours, -2.5);
      expect(task.executionSpeedLabel, 'Ahead of Schedule');
      expect(task.actionsTaken, 'Verified all shelves.');
      expect(task.photoUrls, ['/media/proof.jpg']);
    });

    test('AppState loads assignable users and creates single & bulk GM tasks', () async {
      final fakeRepo = FakeGmRepository();
      final state = AppState(gmRepository: fakeRepo);

      final users = await state.loadGmAssignableUsers(branch: 1, department: 4);
      expect(users.length, 1);
      expect(users.first.id, 42);

      // Single Mid-Level Task with assigneeId
      final singleOk = await state.createGmTaskWithApi(
        title: 'Monthly Stock Audit Verification',
        details: 'Verify stock variance',
        branch: 'DF-MAIN - DayFresh Main Store',
        department: 'Fresh Produce',
        executionLevel: 'Mid-Level',
        assignedTo: users.first.displayLabel,
        assigneeId: users.first.id,
        targetExecutionDate: DateTime(2026, 12, 3),
        deadline: DateTime(2026, 12, 4, 18, 0),
      );

      expect(singleOk, isTrue);
      expect(fakeRepo.lastCreatedTaskPayload?['level'], 'mid_level');
      expect(fakeRepo.lastCreatedTaskPayload?['assigned_to'], 42);

      // Bulk Create Tasks (branch: "all", department: "all")
      final bulkOk = await state.createGmTaskWithApi(
        title: 'Regional Opening Readiness Check',
        details: 'Confirm signage',
        branch: 'All Branches',
        department: 'All Departments',
        executionLevel: 'Mid-Level',
        assignedTo: 'All Store / Department Managers (SM/DM)',
        targetExecutionDate: DateTime(2026, 12, 3),
        deadline: DateTime(2026, 12, 4, 18, 0),
      );

      expect(bulkOk, isTrue);
      expect(fakeRepo.lastCreatedTaskPayload?['branch'], 'all');
      expect(fakeRepo.lastCreatedTaskPayload?['department'], 'all');
    });

    test('AppState supports GM update, close task, export job, and mark all notifications read', () async {
      final fakeRepo = FakeGmRepository();
      final state = AppState(gmRepository: fakeRepo);

      state.pendingTasks.insert(
        0,
        TaskItem(
          id: 'api-task-101',
          rawId: 101,
          title: 'Monthly Stock Audit',
          time: '10:00 AM',
          priority: TaskPriority.high,
          description: 'Audit',
        ),
      );

      final updated = await state.updateGmTaskWithApi(
        taskId: 'api-task-101',
        title: 'Monthly Stock Audit (Priority)',
      );
      expect(updated, isTrue);
      expect(fakeRepo.lastUpdatedTaskId, '101');
      expect(fakeRepo.lastUpdatePatch?['name'], 'Monthly Stock Audit (Priority)');

      final closed = await state.closeGmTaskWithApi(
        taskId: 'api-task-101',
        closureNote: 'Approved and closed by GM.',
      );
      expect(closed, isTrue);
      expect(fakeRepo.lastClosedTaskId, '101');
      expect(fakeRepo.lastClosureNote, 'Approved and closed by GM.');

      final job = await state.createGmExportJob(format: 'xlsx', branchId: 1);
      expect(job, isNotNull);
      expect(job!.id, 99);
      expect(fakeRepo.lastExportJobPayload?['format'], 'xlsx');

      final notifOk = await state.markAllNotificationsReadWithApi();
      expect(notifOk, isTrue);
      expect(fakeRepo.markedAllReadCalled, isTrue);
    });
  });
}
