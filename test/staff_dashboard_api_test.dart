import 'package:flutter_test/flutter_test.dart';
import 'package:dayfresh_app/models/staff_dashboard_model.dart';
import 'package:dayfresh_app/providers/app_state.dart';
import 'package:dayfresh_app/services/staff_api_service.dart';

class MockStaffApiService implements StaffApiService {
  final Map<String, dynamic> summaryResponse;

  MockStaffApiService({required this.summaryResponse});

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary() async => summaryResponse;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  final Map<String, dynamic> sampleStaffDashboardJson = {
    "profile": {
      "name": "John Doe",
      "username": "john_doe",
      "role": "Staff",
      "branch": "DF-MAIN - DayFresh Main Store",
      "department": "Fresh Produce"
    },
    "daily_checklist_overview": {
      "total": 5,
      "completed": {
        "count": 3,
        "percentage": 60.0
      },
      "pending": {
        "count": 2,
        "percentage": 40.0
      },
      "arrears": {
        "count": 0,
        "percentage": 0.0
      }
    },
    "checklist_breakup": {
      "completed": {
        "count": 3,
        "percentage": 60.0
      },
      "pending": {
        "count": 2,
        "percentage": 40.0
      },
      "arrears": {
        "count": 0,
        "percentage": 0.0
      }
    },
    "today_status": {
      "completed": 3,
      "pending": 2
    },
    "store_department_sections": {
      "total": 9,
      "sections": [
        {
          "section_id": "SEC-01",
          "name": "Fresh Produce",
          "supervisor": "Maria Santos",
          "audit_score": 100
        },
        {
          "section_id": "SEC-02",
          "name": "Dairy & Chilled Foods",
          "supervisor": "Ahmed Khan",
          "audit_score": 100
        },
        {
          "section_id": "SEC-03",
          "name": "Meat & Butchery",
          "supervisor": "Elena Rostova",
          "audit_score": 50
        },
        {
          "section_id": "SEC-04",
          "name": "Bakery",
          "supervisor": "David Brown",
          "audit_score": 100
        },
        {
          "section_id": "SEC-05",
          "name": "Grocery",
          "supervisor": "Sarah Williams",
          "audit_score": 100
        },
        {
          "section_id": "SEC-06",
          "name": "Frozen Foods",
          "supervisor": "Mike Johnson",
          "audit_score": 100
        },
        {
          "section_id": "SEC-07",
          "name": "Beverages",
          "supervisor": "Emily Davis",
          "audit_score": 100
        },
        {
          "section_id": "SEC-08",
          "name": "Household",
          "supervisor": "Robert Miller",
          "audit_score": 100
        },
        {
          "section_id": "SEC-09",
          "name": "Personal Care",
          "supervisor": "Lisa Wilson",
          "audit_score": 100
        }
      ]
    },
    "section_registers": {
      "submitted": 2
    },
    "tasks": {
      "pending": 3,
      "completed": 5
    }
  };

  group('Staff Dashboard API Model Tests', () {
    test('StaffDashboardModel correctly deserializes user payload', () {
      final model = StaffDashboardModel.fromJson(sampleStaffDashboardJson);

      // Profile checks
      expect(model.profile.name, 'John Doe');
      expect(model.profile.username, 'john_doe');
      expect(model.profile.role, 'Staff');
      expect(model.profile.branch, 'DF-MAIN - DayFresh Main Store');
      expect(model.profile.department, 'Fresh Produce');

      // Daily checklist overview checks
      expect(model.dailyChecklistOverview.total, 5);
      expect(model.dailyChecklistOverview.completed.count, 3);
      expect(model.dailyChecklistOverview.completed.percentage, 60.0);
      expect(model.dailyChecklistOverview.pending.count, 2);
      expect(model.dailyChecklistOverview.pending.percentage, 40.0);
      expect(model.dailyChecklistOverview.arrears.count, 0);
      expect(model.dailyChecklistOverview.arrears.percentage, 0.0);

      // Checklist breakup checks
      expect(model.checklistBreakup.completed.count, 3);
      expect(model.checklistBreakup.pending.count, 2);
      expect(model.checklistBreakup.arrears.count, 0);

      // Today status checks
      expect(model.todayStatus.completed, 3);
      expect(model.todayStatus.pending, 2);

      // Store department sections checks
      expect(model.storeDepartmentSections.total, 9);
      expect(model.storeDepartmentSections.sections.length, 9);
      expect(model.storeDepartmentSections.sections[0].sectionId, 'SEC-01');
      expect(model.storeDepartmentSections.sections[0].name, 'Fresh Produce');
      expect(model.storeDepartmentSections.sections[0].supervisor, 'Maria Santos');
      expect(model.storeDepartmentSections.sections[0].auditScore, 100);

      expect(model.storeDepartmentSections.sections[2].sectionId, 'SEC-03');
      expect(model.storeDepartmentSections.sections[2].name, 'Meat & Butchery');
      expect(model.storeDepartmentSections.sections[2].auditScore, 50);

      // Section registers
      expect(model.sectionRegisters.submitted, 2);

      // Tasks overview
      expect(model.tasks.pending, 3);
      expect(model.tasks.completed, 5);
      expect(model.tasks.total, 8);
      expect(model.tasks.progressPercentage, 63);
    });

    test('StaffDashboardModel.isStaffDashboardJson correctly detects payload', () {
      expect(StaffDashboardModel.isStaffDashboardJson(sampleStaffDashboardJson), isTrue);
      expect(StaffDashboardModel.isStaffDashboardJson({'random': 'data'}), isFalse);
    });

    test('AppState parses Staff Dashboard payload and updates metrics and profile', () async {
      final mockApi = MockStaffApiService(summaryResponse: sampleStaffDashboardJson);
      final state = AppState(apiService: mockApi);

      expect(state.staffDashboardData, isNull);

      await state.loadDashboardSummary();

      expect(state.staffDashboardData, isNotNull);
      expect(state.currentUser.name, 'John Doe');
      expect(state.currentUser.department, 'Fresh Produce');
      expect(state.currentUser.storeBranch, 'DF-MAIN - DayFresh Main Store');

      expect(state.totalTasksCount, 8);
      expect(state.pendingTasksCount, 3);
      expect(state.submittedTasksCount, 5);
      expect(state.progressPercentage, 63);
      expect(state.arrearsCount, 0);
    });
  });
}
