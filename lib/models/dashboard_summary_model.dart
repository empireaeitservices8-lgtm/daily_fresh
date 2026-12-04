/// DayFresh Enterprise Dashboard Summary Model
/// Matches GET /dashboard/summary/ API schema
class MetricOverviewItem {
  final int count;
  final String status;

  const MetricOverviewItem({
    required this.count,
    required this.status,
  });

  factory MetricOverviewItem.fromJson(
    Map<String, dynamic>? json, {
    int defaultCount = 0,
    String defaultStatus = 'Active',
  }) {
    if (json == null) {
      return MetricOverviewItem(count: defaultCount, status: defaultStatus);
    }
    final countVal = json['count'] is int
        ? json['count'] as int
        : int.tryParse(json['count']?.toString() ?? '') ?? defaultCount;
    final statusVal = json['status']?.toString() ?? defaultStatus;
    return MetricOverviewItem(count: countVal, status: statusVal);
  }
}

class ComplianceRateOverviewItem {
  final double percentage;
  final String status;

  const ComplianceRateOverviewItem({
    required this.percentage,
    required this.status,
  });

  factory ComplianceRateOverviewItem.fromJson(
    Map<String, dynamic>? json, {
    double defaultPercentage = 0.0,
    String defaultStatus = 'No Data',
  }) {
    if (json == null) {
      return ComplianceRateOverviewItem(
        percentage: defaultPercentage,
        status: defaultStatus,
      );
    }
    final pctVal = json['percentage'] is num
        ? (json['percentage'] as num).toDouble()
        : double.tryParse(json['percentage']?.toString() ?? '') ?? defaultPercentage;
    final statusVal = json['status']?.toString() ?? defaultStatus;
    return ComplianceRateOverviewItem(percentage: pctVal, status: statusVal);
  }
}

class OverallOverview {
  final MetricOverviewItem regionalBranches;
  final MetricOverviewItem sopDepartments;
  final MetricOverviewItem staffOnDuty;
  final ComplianceRateOverviewItem complianceRate;

  const OverallOverview({
    required this.regionalBranches,
    required this.sopDepartments,
    required this.staffOnDuty,
    required this.complianceRate,
  });

  factory OverallOverview.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const OverallOverview(
        regionalBranches: MetricOverviewItem(count: 0, status: 'Active'),
        sopDepartments: MetricOverviewItem(count: 0, status: 'Active'),
        staffOnDuty: MetricOverviewItem(count: 0, status: 'Roster'),
        complianceRate: ComplianceRateOverviewItem(percentage: 0.0, status: 'No Data'),
      );
    }
    return OverallOverview(
      regionalBranches: MetricOverviewItem.fromJson(
        json['regional_branches'] as Map<String, dynamic>?,
        defaultCount: 0,
        defaultStatus: 'Active',
      ),
      sopDepartments: MetricOverviewItem.fromJson(
        json['sop_departments'] as Map<String, dynamic>?,
        defaultCount: 0,
        defaultStatus: 'Active',
      ),
      staffOnDuty: MetricOverviewItem.fromJson(
        json['staff_on_duty'] as Map<String, dynamic>?,
        defaultCount: 0,
        defaultStatus: 'Roster',
      ),
      complianceRate: ComplianceRateOverviewItem.fromJson(
        json['compliance_rate'] as Map<String, dynamic>?,
        defaultPercentage: 0.0,
        defaultStatus: 'No Data',
      ),
    );
  }
}

class OperationalTaskPipeline {
  final int total;
  final int pending;
  final int inProgress;
  final int completed;
  final int overdue;

  const OperationalTaskPipeline({
    required this.total,
    required this.pending,
    required this.inProgress,
    required this.completed,
    required this.overdue,
  });

  factory OperationalTaskPipeline.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const OperationalTaskPipeline(
        total: 0,
        pending: 0,
        inProgress: 0,
        completed: 0,
        overdue: 0,
      );
    }
    int parseInt(dynamic val, int defaultVal) {
      if (val is int) return val;
      if (val != null) return int.tryParse(val.toString()) ?? defaultVal;
      return defaultVal;
    }

    return OperationalTaskPipeline(
      total: parseInt(json['total'], 0),
      pending: parseInt(json['pending'], 0),
      inProgress: parseInt(json['in_progress'] ?? json['inProgress'], 0),
      completed: parseInt(json['completed'], 0),
      overdue: parseInt(json['overdue'], 0),
    );
  }
}

class DelegatedTasksPipeline {
  final int total;

  const DelegatedTasksPipeline({required this.total});

  factory DelegatedTasksPipeline.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DelegatedTasksPipeline(total: 0);
    final count = json['total'] is int
        ? json['total'] as int
        : int.tryParse(json['total']?.toString() ?? '0') ?? 0;
    return DelegatedTasksPipeline(total: count);
  }
}

class DashboardSummaryModel {
  final OverallOverview overallOverview;
  final OperationalTaskPipeline operationalTaskPipeline;
  final DelegatedTasksPipeline delegatedTasksPipeline;
  final Map<String, dynamic> rawJson;

  const DashboardSummaryModel({
    required this.overallOverview,
    required this.operationalTaskPipeline,
    required this.delegatedTasksPipeline,
    this.rawJson = const {},
  });

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    // Top-level new enterprise blueprint schema
    if (json.containsKey('overall_overview') ||
        json.containsKey('operational_task_pipeline') ||
        json.containsKey('delegated_tasks_pipeline')) {
      return DashboardSummaryModel(
        overallOverview: OverallOverview.fromJson(
            json['overall_overview'] as Map<String, dynamic>?),
        operationalTaskPipeline: OperationalTaskPipeline.fromJson(
            json['operational_task_pipeline'] as Map<String, dynamic>?),
        delegatedTasksPipeline: DelegatedTasksPipeline.fromJson(
            json['delegated_tasks_pipeline'] as Map<String, dynamic>?),
        rawJson: json,
      );
    }

    // Flat schema compatibility
    final branchesCount = json['total_branches'] is int
        ? json['total_branches'] as int
        : (json['regional_branches'] is int ? json['regional_branches'] as int : 0);
    final deptsCount = json['total_departments'] is int
        ? json['total_departments'] as int
        : (json['sop_departments'] is int ? json['sop_departments'] as int : 0);
    final staffCount = json['total_staff'] is int
        ? json['total_staff'] as int
        : (json['staff_on_duty'] is int ? json['staff_on_duty'] as int : 0);
    final rawRate = json['compliance_rate'];
    final double rate = (rawRate is num)
        ? (rawRate <= 1.0 ? rawRate * 100 : rawRate.toDouble())
        : 0.0;

    return DashboardSummaryModel(
      overallOverview: OverallOverview(
        regionalBranches: MetricOverviewItem(count: branchesCount, status: 'Active'),
        sopDepartments: MetricOverviewItem(
            count: deptsCount, status: deptsCount > 0 ? 'Optimal' : 'Needs Attention'),
        staffOnDuty: MetricOverviewItem(count: staffCount, status: 'Roster'),
        complianceRate: ComplianceRateOverviewItem(
            percentage: rate, status: rate >= 80 ? 'On Track' : (rate > 0 ? 'At Risk' : 'No Data')),
      ),
      operationalTaskPipeline: OperationalTaskPipeline(
        total: json['total_tasks'] is int ? json['total_tasks'] as int : 0,
        pending: json['pending_tasks'] is int ? json['pending_tasks'] as int : 0,
        inProgress: json['in_progress_tasks'] is int ? json['in_progress_tasks'] as int : 0,
        completed: json['completed_tasks'] is int ? json['completed_tasks'] as int : 0,
        overdue: json['overdue_tasks'] is int ? json['overdue_tasks'] as int : 0,
      ),
      delegatedTasksPipeline: DelegatedTasksPipeline(
        total: json['delegated_tasks'] is int ? json['delegated_tasks'] as int : 0,
      ),
      rawJson: json,
    );
  }

  Map<String, dynamic> toJson() => {
        'overall_overview': {
          'regional_branches': {
            'count': overallOverview.regionalBranches.count,
            'status': overallOverview.regionalBranches.status,
          },
          'sop_departments': {
            'count': overallOverview.sopDepartments.count,
            'status': overallOverview.sopDepartments.status,
          },
          'staff_on_duty': {
            'count': overallOverview.staffOnDuty.count,
            'status': overallOverview.staffOnDuty.status,
          },
          'compliance_rate': {
            'percentage': overallOverview.complianceRate.percentage,
            'status': overallOverview.complianceRate.status,
          },
        },
        'operational_task_pipeline': {
          'total': operationalTaskPipeline.total,
          'pending': operationalTaskPipeline.pending,
          'in_progress': operationalTaskPipeline.inProgress,
          'completed': operationalTaskPipeline.completed,
          'overdue': operationalTaskPipeline.overdue,
        },
        'delegated_tasks_pipeline': {
          'total': delegatedTasksPipeline.total,
        },
      };

  static const DashboardSummaryModel defaultSummary = DashboardSummaryModel(
    overallOverview: OverallOverview(
      regionalBranches: MetricOverviewItem(count: 1, status: 'Active'),
      sopDepartments: MetricOverviewItem(count: 0, status: 'Needs Attention'),
      staffOnDuty: MetricOverviewItem(count: 8, status: 'Roster'),
      complianceRate: ComplianceRateOverviewItem(percentage: 50.0, status: 'At Risk'),
    ),
    operationalTaskPipeline: OperationalTaskPipeline(
      total: 13,
      pending: 8,
      inProgress: 0,
      completed: 5,
      overdue: 0,
    ),
    delegatedTasksPipeline: DelegatedTasksPipeline(total: 2),
  );
}

