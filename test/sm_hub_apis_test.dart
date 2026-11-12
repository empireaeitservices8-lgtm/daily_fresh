import 'package:flutter_test/flutter_test.dart';
import 'package:dayfresh_app/api_endpoints/api_endpoints.dart';
import 'package:dayfresh_app/models/sm_hub_models.dart';
import 'package:dayfresh_app/repositories/sm_repository.dart';
import 'package:dayfresh_app/providers/app_state.dart';

class MockSmRepository extends SmRepository {
  @override
  Future<SmEodReportsResponse> fetchEodReports() async {
    return SmEodReportsResponse.fromJson({
      "cutoff_time": "13:00",
      "total_reports": 5,
      "reports": [
        {
          "id": 1,
          "report_type": "Inventory Operations",
          "status": "completed",
          "submitter": "John Doe",
          "submission_time": "12:30 PM",
          "date": "May 15, 2024",
          "action": "View Report"
        },
        {
          "id": 2,
          "report_type": "Warehouse Operations",
          "status": "completed",
          "submitter": "Jane Smith",
          "submission_time": "12:45 PM",
          "date": "May 15, 2024",
          "action": "View Report"
        }
      ]
    });
  }

  @override
  Future<SmAuditReviewResponse> fetchAuditReview() async {
    return SmAuditReviewResponse.fromJson({
      "audit_logs": {
        "total": 15,
        "logs": [
          {
            "id": 1,
            "action": "Task Created",
            "user": "SM S",
            "timestamp": "May 15, 2024 10:00 AM",
            "details": "Created new task Gshah"
          },
          {
            "id": 2,
            "action": "Checklist Submitted",
            "user": "John Doe",
            "timestamp": "May 15, 2024 12:30 PM",
            "details": "Submitted inventory checklist"
          }
        ]
      },
      "arrears": {
        "total": 2,
        "items": [
          {
            "id": 1,
            "source": "checklist",
            "date": "May 14, 2024",
            "status": "open",
            "reason": "Missed submission deadline"
          },
          {
            "id": 2,
            "source": "task",
            "date": "May 14, 2024",
            "status": "open",
            "reason": "Task overdue"
          }
        ]
      }
    });
  }
}

void main() {
  group('Store Manager Hub Models & Endpoints Tests', () {
    test('API Endpoints are configured correctly', () {
      expect(APIEndPoints.storeManagerEodReports, '/store-manager/eod-reports/');
      expect(APIEndPoints.storeManagerAuditReview, '/store-manager/audit-review/');
    });

    test('SmEodReportsResponse correctly parses user JSON payload', () {
      final json = {
        "cutoff_time": "13:00",
        "total_reports": 5,
        "reports": [
          {
            "id": 1,
            "report_type": "Inventory Operations",
            "status": "completed",
            "submitter": "John Doe",
            "submission_time": "12:30 PM",
            "date": "May 15, 2024",
            "action": "View Report"
          },
          {
            "id": 2,
            "report_type": "Warehouse Operations",
            "status": "completed",
            "submitter": "Jane Smith",
            "submission_time": "12:45 PM",
            "date": "May 15, 2024",
            "action": "View Report"
          }
        ]
      };

      final response = SmEodReportsResponse.fromJson(json);
      expect(response.cutoffTime, '13:00');
      expect(response.totalReports, 5);
      expect(response.reports.length, 2);

      final r1 = response.reports[0];
      expect(r1.id, 1);
      expect(r1.reportType, 'Inventory Operations');
      expect(r1.status, 'completed');
      expect(r1.isCompleted, isTrue);
      expect(r1.submitter, 'John Doe');
      expect(r1.submissionTime, '12:30 PM');
      expect(r1.date, 'May 15, 2024');
      expect(r1.action, 'View Report');

      final r2 = response.reports[1];
      expect(r2.id, 2);
      expect(r2.reportType, 'Warehouse Operations');
      expect(r2.status, 'completed');
      expect(r2.submitter, 'Jane Smith');
      expect(r2.submissionTime, '12:45 PM');
    });

    test('SmAuditReviewResponse correctly parses user JSON payload', () {
      final json = {
        "audit_logs": {
          "total": 15,
          "logs": [
            {
              "id": 1,
              "action": "Task Created",
              "user": "SM S",
              "timestamp": "May 15, 2024 10:00 AM",
              "details": "Created new task Gshah"
            },
            {
              "id": 2,
              "action": "Checklist Submitted",
              "user": "John Doe",
              "timestamp": "May 15, 2024 12:30 PM",
              "details": "Submitted inventory checklist"
            }
          ]
        },
        "arrears": {
          "total": 2,
          "items": [
            {
              "id": 1,
              "source": "checklist",
              "date": "May 14, 2024",
              "status": "open",
              "reason": "Missed submission deadline"
            },
            {
              "id": 2,
              "source": "task",
              "date": "May 14, 2024",
              "status": "open",
              "reason": "Task overdue"
            }
          ]
        }
      };

      final response = SmAuditReviewResponse.fromJson(json);
      expect(response.totalAuditLogs, 15);
      expect(response.auditLogs.length, 2);
      expect(response.totalArrears, 2);
      expect(response.arrears.length, 2);

      final log1 = response.auditLogs[0];
      expect(log1.id, 1);
      expect(log1.action, 'Task Created');
      expect(log1.user, 'SM S');
      expect(log1.timestamp, 'May 15, 2024 10:00 AM');
      expect(log1.details, 'Created new task Gshah');

      final arr1 = response.arrears[0];
      expect(arr1.id, 1);
      expect(arr1.source, 'checklist');
      expect(arr1.isChecklist, isTrue);
      expect(arr1.isTask, isFalse);
      expect(arr1.date, 'May 14, 2024');
      expect(arr1.status, 'open');
      expect(arr1.reason, 'Missed submission deadline');

      final arr2 = response.arrears[1];
      expect(arr2.id, 2);
      expect(arr2.source, 'task');
      expect(arr2.isChecklist, isFalse);
      expect(arr2.isTask, isTrue);
      expect(arr2.reason, 'Task overdue');
    });

    test('AppState updates EOD reports and Audit Review when called', () async {
      final state = AppState(smRepository: MockSmRepository());

      expect(state.smEodReportsData, isNull);
      expect(state.smAuditReviewData, isNull);

      final eod = await state.refreshSmEodReports();
      expect(eod, isNotNull);
      expect(eod!.totalReports, 5);
      expect(state.smEodReportsData, isNotNull);
      expect(state.smEodReportsData!.reports.length, 2);

      final audit = await state.refreshSmAuditReview();
      expect(audit, isNotNull);
      expect(audit!.totalAuditLogs, 15);
      expect(audit.totalArrears, 2);
      expect(state.smAuditReviewData, isNotNull);
      expect(state.smAuditReviewData!.auditLogs.length, 2);
      expect(state.smAuditReviewData!.arrears.length, 2);
    });
  });
}

