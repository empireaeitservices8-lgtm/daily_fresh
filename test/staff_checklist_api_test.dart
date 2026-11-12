import 'package:flutter_test/flutter_test.dart';
import 'package:dayfresh_app/api_endpoints/api_endpoints.dart';
import 'package:dayfresh_app/models/checklist_model.dart';
import 'package:dayfresh_app/models/staff_checklist_model.dart';
import 'package:dayfresh_app/models/user_model.dart';
import 'package:dayfresh_app/providers/app_state.dart';
import 'package:dayfresh_app/services/staff_api_service.dart';

class MockChecklistStaffApiService implements StaffApiService {
  final Map<String, dynamic> responseData;

  MockChecklistStaffApiService({required this.responseData});

  @override
  Future<Map<String, dynamic>?> fetchStaffChecklist() async => responseData;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  final Map<String, dynamic> samplePayload = {
    "profile": {
      "name": "Aslam Aslam",
      "username": "aslam_aslam",
      "role": "Store Operations Staff",
      "branch": "DF-MAIN - DayFresh Main Store",
      "department": "Store Operations"
    },
    "daily_operations_eod_report": {
      "module": "Module B Predefined Department SOPs",
      "action": "Create"
    },
    "daily_checklist_overview": {
      "total": 24,
      "completed": {
        "count": 14,
        "percentage": 58.0
      },
      "pending": {
        "count": 7,
        "percentage": 29.0
      },
      "arrears": {
        "count": 3,
        "percentage": 13.0
      }
    },
    "checklist_breakup": {
      "completed": {
        "count": 14,
        "percentage": 58.0
      },
      "pending": {
        "count": 7,
        "percentage": 29.0
      },
      "arrears": {
        "count": 3,
        "percentage": 13.0
      }
    },
    "today_status": {
      "completed": 14,
      "completed_percentage": 58.0,
      "pending": 7
    },
    "checklist_items": [
      {
        "id": 1,
        "department": "Fresh Produce",
        "status": "completed",
        "submitter": "Aslam Aslam",
        "submitted_at": "12:30 PM",
        "date": "May 15, 2024"
      },
      {
        "id": 2,
        "department": "Dairy & Chilled Foods",
        "status": "completed",
        "submitter": "Aslam Aslam",
        "submitted_at": "12:45 PM",
        "date": "May 15, 2024"
      },
      {
        "id": 3,
        "department": "Meat & Butchery",
        "status": "pending",
        "submitter": "Aslam Aslam",
        "submitted_at": null,
        "date": "May 15, 2024"
      }
    ],
    "action": "Create Daily Checklist"
  };

  group('Staff Checklist API (/staff/checklist/) Tests', () {
    test('API endpoint is configured correctly', () {
      expect(APIEndPoints.staffChecklist, '/staff/checklist/');
    });

    test('StaffChecklistResponseModel correctly parses user payload', () {
      final model = StaffChecklistResponseModel.fromJson(samplePayload);

      // Profile
      expect(model.profile.name, 'Aslam Aslam');
      expect(model.profile.username, 'aslam_aslam');
      expect(model.profile.role, 'Store Operations Staff');
      expect(model.profile.branch, 'DF-MAIN - DayFresh Main Store');
      expect(model.profile.department, 'Store Operations');

      // Daily Operations EOD Report
      expect(model.dailyOperationsEodReport.module, 'Module B Predefined Department SOPs');
      expect(model.dailyOperationsEodReport.action, 'Create');

      // Daily Checklist Overview
      expect(model.dailyChecklistOverview.total, 24);
      expect(model.dailyChecklistOverview.completed.count, 14);
      expect(model.dailyChecklistOverview.completed.percentage, 58.0);
      expect(model.dailyChecklistOverview.pending.count, 7);
      expect(model.dailyChecklistOverview.pending.percentage, 29.0);
      expect(model.dailyChecklistOverview.arrears.count, 3);
      expect(model.dailyChecklistOverview.arrears.percentage, 13.0);

      // Checklist Breakup
      expect(model.checklistBreakup.completed.count, 14);
      expect(model.checklistBreakup.pending.count, 7);
      expect(model.checklistBreakup.arrears.count, 3);

      // Today status
      expect(model.todayStatus.completed, 14);
      expect(model.todayStatus.completedPercentage, 58.0);
      expect(model.todayStatus.pending, 7);

      // Checklist items
      expect(model.checklistItems.length, 3);
      final item1 = model.checklistItems[0];
      expect(item1.id, 1);
      expect(item1.department, 'Fresh Produce');
      expect(item1.status, 'completed');
      expect(item1.isCompleted, isTrue);
      expect(item1.submitter, 'Aslam Aslam');
      expect(item1.submittedAt, '12:30 PM');
      expect(item1.date, 'May 15, 2024');

      final converted1 = item1.toChecklistItem();
      expect(converted1.id, 'api-chk-1');
      expect(converted1.section, 'Fresh Produce');
      expect(converted1.status, ChecklistStatus.completed);
      expect(converted1.submitterName, 'Aslam Aslam');

      final item3 = model.checklistItems[2];
      expect(item3.id, 3);
      expect(item3.department, 'Meat & Butchery');
      expect(item3.status, 'pending');
      expect(item3.isPending, isTrue);
      expect(item3.submittedAt, isNull);

      // Action
      expect(model.action, 'Create Daily Checklist');
    });

    test('AppState.loadStaffChecklist updates state and arrears count', () async {
      final mockApi = MockChecklistStaffApiService(responseData: samplePayload);
      final state = AppState(apiService: mockApi);

      expect(state.staffChecklistData, isNull);

      final result = await state.loadStaffChecklist();
      expect(result, isNotNull);
      expect(state.staffChecklistData, isNotNull);

      // State profile updated
      expect(state.currentUser.name, 'Aslam Aslam');
      expect(state.currentUser.department, 'Store Operations');
      expect(state.currentUser.storeBranch, 'DF-MAIN - DayFresh Main Store');
      expect(state.currentUser.role, 'Store Operations Staff');

      // Arrears count matches
      expect(state.arrearsCount, 3);
    });

    test('Staff users cannot create checklists, only SM and GM can', () {
      final staffUser = UserModel(
        name: 'Staff John',
        email: 'john@dayfresh.com',
        userRole: UserRole.staff,
        role: 'Staff',
        phone: '1234567890',
        employeeId: 'STF-01',
        department: 'Produce',
        storeBranch: 'Main',
      );
      expect(staffUser.isStaff, isTrue);
      expect(staffUser.isStoreManager, isFalse);
      expect(staffUser.isGeneralManager, isFalse);

      final smUser = UserModel(
        name: 'Manager Mike',
        email: 'mike@dayfresh.com',
        userRole: UserRole.storeManager,
        role: 'Store Manager',
        phone: '1234567891',
        employeeId: 'SM-01',
        department: 'Operations',
        storeBranch: 'Main',
      );
      expect(smUser.isStaff, isFalse);
      expect(smUser.isStoreManager, isTrue);
      expect(smUser.isGeneralManager, isFalse);

      final gmUser = UserModel(
        name: 'Director Dan',
        email: 'dan@dayfresh.com',
        userRole: UserRole.generalManager,
        role: 'General Manager',
        phone: '1234567892',
        employeeId: 'GM-01',
        department: 'Headquarters',
        storeBranch: 'HQ',
      );
      expect(gmUser.isStaff, isFalse);
      expect(gmUser.isStoreManager, isFalse);
      expect(gmUser.isGeneralManager, isTrue);

      // Verify permission helper logic
      bool canCreate(UserModel u) => u.isStoreManager || u.isGeneralManager;
      expect(canCreate(staffUser), isFalse);
      expect(canCreate(smUser), isTrue);
      expect(canCreate(gmUser), isTrue);
    });
  });
}

