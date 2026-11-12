// Staff Checklist API Model
// Schema matching GET /staff/checklist/

import 'checklist_model.dart';
import 'staff_dashboard_model.dart';

class DailyOperationsEodReportModel {
  final String module;
  final String action;

  const DailyOperationsEodReportModel({
    required this.module,
    required this.action,
  });

  factory DailyOperationsEodReportModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DailyOperationsEodReportModel(
        module: 'Module B Predefined Department SOPs',
        action: 'Create',
      );
    }
    return DailyOperationsEodReportModel(
      module: json['module']?.toString() ?? 'Module B Predefined Department SOPs',
      action: json['action']?.toString() ?? 'Create',
    );
  }

  Map<String, dynamic> toJson() => {
        'module': module,
        'action': action,
      };
}

class StaffChecklistItemModel {
  final int id;
  final String department;
  final String status;
  final String submitter;
  final String? submittedAt;
  final String date;

  const StaffChecklistItemModel({
    required this.id,
    required this.department,
    required this.status,
    required this.submitter,
    this.submittedAt,
    required this.date,
  });

  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isPending => status.toLowerCase() == 'pending';
  bool get isArrears => status.toLowerCase().contains('arrear');

  factory StaffChecklistItemModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const StaffChecklistItemModel(
        id: 0,
        department: 'General',
        status: 'pending',
        submitter: 'Staff',
        date: '',
      );
    }
    final rawId = json['id'] is int
        ? json['id'] as int
        : int.tryParse(json['id']?.toString() ?? '0') ?? 0;

    return StaffChecklistItemModel(
      id: rawId,
      department: json['department']?.toString() ?? 'General',
      status: json['status']?.toString() ?? 'pending',
      submitter: json['submitter']?.toString() ?? 'Staff',
      submittedAt: json['submitted_at']?.toString(),
      date: json['date']?.toString() ?? '',
    );
  }

  ChecklistItem toChecklistItem() {
    ChecklistStatus s = ChecklistStatus.pending;
    if (isCompleted) {
      s = ChecklistStatus.completed;
    } else if (isArrears) {
      s = ChecklistStatus.arears;
    }

    return ChecklistItem(
      id: 'api-chk-$id',
      title: '$department SOP Checklist',
      section: department,
      dueTime: submittedAt ?? (isCompleted ? 'Completed' : '01:00 PM'),
      status: s,
      submitterName: submitter,
      description: 'Department SOP checklist for $department.',
      notes: date.isNotEmpty ? 'Date: $date' : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'department': department,
        'status': status,
        'submitter': submitter,
        'submitted_at': submittedAt,
        'date': date,
      };
}

class StaffChecklistResponseModel {
  final StaffProfileModel profile;
  final DailyOperationsEodReportModel dailyOperationsEodReport;
  final DailyChecklistOverviewModel dailyChecklistOverview;
  final ChecklistBreakupModel checklistBreakup;
  final TodayStatusModel todayStatus;
  final List<StaffChecklistItemModel> checklistItems;
  final String action;
  final Map<String, dynamic> rawJson;

  const StaffChecklistResponseModel({
    required this.profile,
    required this.dailyOperationsEodReport,
    required this.dailyChecklistOverview,
    required this.checklistBreakup,
    required this.todayStatus,
    required this.checklistItems,
    this.action = 'Create Daily Checklist',
    this.rawJson = const {},
  });

  factory StaffChecklistResponseModel.fromJson(Map<String, dynamic> json) {
    final items = <StaffChecklistItemModel>[];
    if (json['checklist_items'] is List) {
      for (final it in json['checklist_items']) {
        if (it is Map<String, dynamic>) {
          items.add(StaffChecklistItemModel.fromJson(it));
        }
      }
    }

    return StaffChecklistResponseModel(
      profile: StaffProfileModel.fromJson(json['profile'] as Map<String, dynamic>?),
      dailyOperationsEodReport: DailyOperationsEodReportModel.fromJson(
          json['daily_operations_eod_report'] as Map<String, dynamic>?),
      dailyChecklistOverview: DailyChecklistOverviewModel.fromJson(
          json['daily_checklist_overview'] as Map<String, dynamic>?),
      checklistBreakup: ChecklistBreakupModel.fromJson(
          json['checklist_breakup'] as Map<String, dynamic>?),
      todayStatus:
          TodayStatusModel.fromJson(json['today_status'] as Map<String, dynamic>?),
      checklistItems: items,
      action: json['action']?.toString() ?? 'Create Daily Checklist',
      rawJson: json,
    );
  }

  Map<String, dynamic> toJson() => {
        'profile': profile.toJson(),
        'daily_operations_eod_report': dailyOperationsEodReport.toJson(),
        'daily_checklist_overview': dailyChecklistOverview.toJson(),
        'checklist_breakup': checklistBreakup.toJson(),
        'today_status': todayStatus.toJson(),
        'checklist_items': checklistItems.map((e) => e.toJson()).toList(),
        'action': action,
      };
}

