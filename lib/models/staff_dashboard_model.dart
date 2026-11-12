// Staff Dashboard API Model
// Schema matching GET /dashboard/summary/ for Staff role

class StaffProfileModel {
  final String name;
  final String username;
  final String role;
  final String branch;
  final String department;

  const StaffProfileModel({
    required this.name,
    required this.username,
    required this.role,
    required this.branch,
    required this.department,
  });

  factory StaffProfileModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const StaffProfileModel(
        name: 'Staff Member',
        username: 'staff',
        role: 'Staff',
        branch: 'DF-MAIN - DayFresh Main Store',
        department: 'Operations',
      );
    }
    return StaffProfileModel(
      name: json['name']?.toString() ?? 'Staff Member',
      username: json['username']?.toString() ?? 'staff',
      role: json['role']?.toString() ?? 'Staff',
      branch: json['branch']?.toString() ?? 'DF-MAIN - DayFresh Main Store',
      department: json['department']?.toString() ?? 'Operations',
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'username': username,
        'role': role,
        'branch': branch,
        'department': department,
      };
}

class ChecklistStatItem {
  final int count;
  final double percentage;

  const ChecklistStatItem({
    required this.count,
    required this.percentage,
  });

  factory ChecklistStatItem.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const ChecklistStatItem(count: 0, percentage: 0.0);
    }
    final cnt = json['count'] is int
        ? json['count'] as int
        : int.tryParse(json['count']?.toString() ?? '0') ?? 0;
    final pct = json['percentage'] is num
        ? (json['percentage'] as num).toDouble()
        : double.tryParse(json['percentage']?.toString() ?? '0.0') ?? 0.0;
    return ChecklistStatItem(count: cnt, percentage: pct);
  }

  Map<String, dynamic> toJson() => {
        'count': count,
        'percentage': percentage,
      };
}

class DailyChecklistOverviewModel {
  final int total;
  final ChecklistStatItem completed;
  final ChecklistStatItem pending;
  final ChecklistStatItem arrears;

  const DailyChecklistOverviewModel({
    required this.total,
    required this.completed,
    required this.pending,
    required this.arrears,
  });

  factory DailyChecklistOverviewModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DailyChecklistOverviewModel(
        total: 0,
        completed: ChecklistStatItem(count: 0, percentage: 0.0),
        pending: ChecklistStatItem(count: 0, percentage: 0.0),
        arrears: ChecklistStatItem(count: 0, percentage: 0.0),
      );
    }
    final tot = json['total'] is int
        ? json['total'] as int
        : int.tryParse(json['total']?.toString() ?? '0') ?? 0;

    return DailyChecklistOverviewModel(
      total: tot,
      completed: ChecklistStatItem.fromJson(json['completed'] as Map<String, dynamic>?),
      pending: ChecklistStatItem.fromJson(json['pending'] as Map<String, dynamic>?),
      arrears: ChecklistStatItem.fromJson(json['arrears'] as Map<String, dynamic>?),
    );
  }

  Map<String, dynamic> toJson() => {
        'total': total,
        'completed': completed.toJson(),
        'pending': pending.toJson(),
        'arrears': arrears.toJson(),
      };
}

class ChecklistBreakupModel {
  final ChecklistStatItem completed;
  final ChecklistStatItem pending;
  final ChecklistStatItem arrears;

  const ChecklistBreakupModel({
    required this.completed,
    required this.pending,
    required this.arrears,
  });

  factory ChecklistBreakupModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const ChecklistBreakupModel(
        completed: ChecklistStatItem(count: 0, percentage: 0.0),
        pending: ChecklistStatItem(count: 0, percentage: 0.0),
        arrears: ChecklistStatItem(count: 0, percentage: 0.0),
      );
    }
    return ChecklistBreakupModel(
      completed: ChecklistStatItem.fromJson(json['completed'] as Map<String, dynamic>?),
      pending: ChecklistStatItem.fromJson(json['pending'] as Map<String, dynamic>?),
      arrears: ChecklistStatItem.fromJson(json['arrears'] as Map<String, dynamic>?),
    );
  }

  Map<String, dynamic> toJson() => {
        'completed': completed.toJson(),
        'pending': pending.toJson(),
        'arrears': arrears.toJson(),
      };
}

class TodayStatusModel {
  final int completed;
  final int pending;
  final double? completedPercentage;

  const TodayStatusModel({
    required this.completed,
    required this.pending,
    this.completedPercentage,
  });

  factory TodayStatusModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const TodayStatusModel(completed: 0, pending: 0);
    }
    final comp = json['completed'] is int
        ? json['completed'] as int
        : int.tryParse(json['completed']?.toString() ?? '0') ?? 0;
    final pend = json['pending'] is int
        ? json['pending'] as int
        : int.tryParse(json['pending']?.toString() ?? '0') ?? 0;
    final compPct = json['completed_percentage'] is num
        ? (json['completed_percentage'] as num).toDouble()
        : double.tryParse(json['completed_percentage']?.toString() ?? '');

    return TodayStatusModel(
      completed: comp,
      pending: pend,
      completedPercentage: compPct,
    );
  }

  Map<String, dynamic> toJson() => {
        'completed': completed,
        'pending': pending,
        if (completedPercentage != null) 'completed_percentage': completedPercentage,
      };
}

class StoreDepartmentSectionItem {
  final String sectionId;
  final String name;
  final String supervisor;
  final int auditScore;

  const StoreDepartmentSectionItem({
    required this.sectionId,
    required this.name,
    required this.supervisor,
    required this.auditScore,
  });

  factory StoreDepartmentSectionItem.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const StoreDepartmentSectionItem(
        sectionId: '',
        name: 'General Section',
        supervisor: 'Supervisor',
        auditScore: 100,
      );
    }
    final score = json['audit_score'] is int
        ? json['audit_score'] as int
        : int.tryParse(json['audit_score']?.toString() ?? '100') ?? 100;

    return StoreDepartmentSectionItem(
      sectionId: json['section_id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Section',
      supervisor: json['supervisor']?.toString() ?? 'Supervisor',
      auditScore: score,
    );
  }

  Map<String, dynamic> toJson() => {
        'section_id': sectionId,
        'name': name,
        'supervisor': supervisor,
        'audit_score': auditScore,
      };
}

class StoreDepartmentSectionsModel {
  final int total;
  final List<StoreDepartmentSectionItem> sections;

  const StoreDepartmentSectionsModel({
    required this.total,
    required this.sections,
  });

  factory StoreDepartmentSectionsModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const StoreDepartmentSectionsModel(total: 0, sections: []);
    }
    final tot = json['total'] is int
        ? json['total'] as int
        : int.tryParse(json['total']?.toString() ?? '0') ?? 0;

    final list = <StoreDepartmentSectionItem>[];
    if (json['sections'] is List) {
      for (final item in json['sections']) {
        if (item is Map<String, dynamic>) {
          list.add(StoreDepartmentSectionItem.fromJson(item));
        }
      }
    }
    return StoreDepartmentSectionsModel(
      total: tot > 0 ? tot : list.length,
      sections: list,
    );
  }

  Map<String, dynamic> toJson() => {
        'total': total,
        'sections': sections.map((s) => s.toJson()).toList(),
      };
}

class SectionRegistersModel {
  final int submitted;

  const SectionRegistersModel({required this.submitted});

  factory SectionRegistersModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SectionRegistersModel(submitted: 0);
    final sub = json['submitted'] is int
        ? json['submitted'] as int
        : int.tryParse(json['submitted']?.toString() ?? '0') ?? 0;
    return SectionRegistersModel(submitted: sub);
  }

  Map<String, dynamic> toJson() => {'submitted': submitted};
}

class StaffTasksOverviewModel {
  final int pending;
  final int completed;

  const StaffTasksOverviewModel({
    required this.pending,
    required this.completed,
  });

  int get total => pending + completed;

  int get progressPercentage =>
      total > 0 ? ((completed / total) * 100).round() : 0;

  factory StaffTasksOverviewModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const StaffTasksOverviewModel(pending: 0, completed: 0);
    }
    final pend = json['pending'] is int
        ? json['pending'] as int
        : int.tryParse(json['pending']?.toString() ?? '0') ?? 0;
    final comp = json['completed'] is int
        ? json['completed'] as int
        : int.tryParse(json['completed']?.toString() ?? '0') ?? 0;
    return StaffTasksOverviewModel(pending: pend, completed: comp);
  }

  Map<String, dynamic> toJson() => {
        'pending': pending,
        'completed': completed,
      };
}

class StaffDashboardModel {
  final StaffProfileModel profile;
  final DailyChecklistOverviewModel dailyChecklistOverview;
  final ChecklistBreakupModel checklistBreakup;
  final TodayStatusModel todayStatus;
  final StoreDepartmentSectionsModel storeDepartmentSections;
  final SectionRegistersModel sectionRegisters;
  final StaffTasksOverviewModel tasks;
  final Map<String, dynamic> rawJson;

  const StaffDashboardModel({
    required this.profile,
    required this.dailyChecklistOverview,
    required this.checklistBreakup,
    required this.todayStatus,
    required this.storeDepartmentSections,
    required this.sectionRegisters,
    required this.tasks,
    this.rawJson = const {},
  });

  factory StaffDashboardModel.fromJson(Map<String, dynamic> json) {
    return StaffDashboardModel(
      profile: StaffProfileModel.fromJson(json['profile'] as Map<String, dynamic>?),
      dailyChecklistOverview: DailyChecklistOverviewModel.fromJson(
          json['daily_checklist_overview'] as Map<String, dynamic>?),
      checklistBreakup: ChecklistBreakupModel.fromJson(
          json['checklist_breakup'] as Map<String, dynamic>?),
      todayStatus:
          TodayStatusModel.fromJson(json['today_status'] as Map<String, dynamic>?),
      storeDepartmentSections: StoreDepartmentSectionsModel.fromJson(
          json['store_department_sections'] as Map<String, dynamic>?),
      sectionRegisters: SectionRegistersModel.fromJson(
          json['section_registers'] as Map<String, dynamic>?),
      tasks: StaffTasksOverviewModel.fromJson(json['tasks'] as Map<String, dynamic>?),
      rawJson: json,
    );
  }

  static bool isStaffDashboardJson(Map<String, dynamic> json) {
    return json.containsKey('daily_checklist_overview') ||
        json.containsKey('checklist_breakup') ||
        (json.containsKey('profile') && json.containsKey('tasks'));
  }
}

