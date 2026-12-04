import 'package:flutter_test/flutter_test.dart';
import 'package:dayfresh_app/api_endpoints/api_endpoints.dart';
import 'package:dayfresh_app/models/task_submission_model.dart';
import 'package:dayfresh_app/models/task_model.dart';
import 'package:dayfresh_app/providers/app_state.dart';
import 'package:dayfresh_app/services/staff_api_service.dart';

class MockStaffTaskApiService implements StaffApiService {
  String? lastCalledEndpoint;
  Map<String, dynamic>? lastSubmittedPayload;

  @override
  Future<bool> submitTask({
    required String taskId,
    required Map<String, dynamic> data,
  }) async {
    lastCalledEndpoint = APIEndPoints.staffTaskSubmission(taskId);
    lastSubmittedPayload = data;
    return true;
  }

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary() async => null;

  @override
  Future<List<TaskItem>> fetchTasks({String? status, String? level}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('Task Submission API (/staff/task-submission/:id/) Tests', () {
    test('API EndPoints configure staffTaskSubmission endpoint correctly', () {
      expect(APIEndPoints.staffTaskSubmission(1), '/staff/task-submission/1/');
      expect(APIEndPoints.staffTaskSubmission('1'), '/staff/task-submission/1/');
      expect(APIEndPoints.staffTaskSubmission('task-1'), '/staff/task-submission/1/');
      expect(APIEndPoints.staffTaskSubmission('api-task-1'), '/staff/task-submission/1/');
      expect(APIEndPoints.staffTaskSubmission('sub-1'), '/staff/task-submission/1/');
    });

    test('TaskSubmissionPayload serializes exact Postman keys', () {
      final payload = TaskSubmissionPayload(
        skuCountChecked: 150,
        discrepancyFound: true,
        challengesNotes: 'Some SKUs were missing from the system',
        actionsTaken: 'Reported to manager for investigation',
      );

      final json = payload.toJson();
      expect(json['sku_count_checked'], 150);
      expect(json['discrepancy_found'], true);
      expect(json['challenges_notes'], 'Some SKUs were missing from the system');
      expect(json['actions_taken'], 'Reported to manager for investigation');
    });

    test('TaskSubmissionResponse deserializes 201 Created Postman response', () {
      final postmanResponse = {
        "id": 1,
        "task_id": 1,
        "task_name": "Weekly Inventory Audit",
        "status": "submitted",
        "message": "Task submitted successfully"
      };

      final resp = TaskSubmissionResponse.fromJson(postmanResponse);
      expect(resp.id, 1);
      expect(resp.taskId, 1);
      expect(resp.taskName, 'Weekly Inventory Audit');
      expect(resp.status, 'submitted');
      expect(resp.message, 'Task submitted successfully');
    });

    test('AppState.submitTask sends exact audit details to API service', () async {
      final mockApi = MockStaffTaskApiService();
      final appState = AppState(apiService: mockApi);

      // Add task
      final task = TaskItem(
        id: 'api-task-1',
        title: 'Weekly Inventory Audit',
        time: '11:00 AM',
        priority: TaskPriority.high,
        status: TaskStatus.pending,
        description: 'Conduct weekly inventory count and verify SKU levels',
      );
      appState.pendingTasks.insert(0, task);

      final result = await appState.submitTask(
        taskId: 'api-task-1',
        skuCount: 150,
        skuCountChecked: 150,
        discrepancyFound: true,
        discrepancyDetails: 'Some SKUs were missing from the system',
        challengesNotes: 'Some SKUs were missing from the system',
        actionsTaken: 'Reported to manager for investigation',
        details: 'Reported to manager for investigation',
      );

      expect(result, isTrue);
      expect(mockApi.lastCalledEndpoint, '/staff/task-submission/1/');
      expect(mockApi.lastSubmittedPayload, isNotNull);
      expect(mockApi.lastSubmittedPayload!['sku_count_checked'], 150);
      expect(mockApi.lastSubmittedPayload!['discrepancy_found'], true);
      expect(mockApi.lastSubmittedPayload!['challenges_notes'],
          'Some SKUs were missing from the system');
      expect(mockApi.lastSubmittedPayload!['actions_taken'],
          'Reported to manager for investigation');
    });
  });
}
