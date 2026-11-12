// Store Manager EOD Reports & Audit Review Models
// Formatted according to store-manager/eod-reports/ and store-manager/audit-review/ APIs

class SmEodReportItem {
  final int id;
  final String reportType;
  final String status;
  final String submitter;
  final String submissionTime;
  final String date;
  final String action;

  const SmEodReportItem({
    required this.id,
    required this.reportType,
    required this.status,
    required this.submitter,
    required this.submissionTime,
    required this.date,
    this.action = 'View Report',
  });

  factory SmEodReportItem.fromJson(Map<String, dynamic> json) {
    return SmEodReportItem(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      reportType: json['report_type']?.toString() ?? 'Operations Report',
      status: json['status']?.toString() ?? 'pending',
      submitter: json['submitter']?.toString() ?? 'Staff Member',
      submissionTime: json['submission_time']?.toString() ?? '--',
      date: json['date']?.toString() ?? '',
      action: json['action']?.toString() ?? 'View Report',
    );
  }

  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isArrears => status.toLowerCase().contains('arrear');
  bool get isPending => status.toLowerCase() == 'pending';
}

class SmEodReportsResponse {
  final String cutoffTime;
  final int totalReports;
  final List<SmEodReportItem> reports;

  const SmEodReportsResponse({
    this.cutoffTime = '13:00',
    this.totalReports = 0,
    this.reports = const [],
  });

  factory SmEodReportsResponse.fromJson(Map<String, dynamic> json) {
    final list = <SmEodReportItem>[];
    if (json['reports'] is List) {
      for (final r in json['reports']) {
        if (r is Map<String, dynamic>) {
          list.add(SmEodReportItem.fromJson(r));
        }
      }
    }
    return SmEodReportsResponse(
      cutoffTime: json['cutoff_time']?.toString() ?? '13:00',
      totalReports: json['total_reports'] is int
          ? json['total_reports'] as int
          : int.tryParse(json['total_reports']?.toString() ?? '') ?? list.length,
      reports: list,
    );
  }
}

class SmAuditLogItem {
  final int id;
  final String action;
  final String user;
  final String timestamp;
  final String details;

  const SmAuditLogItem({
    required this.id,
    required this.action,
    required this.user,
    required this.timestamp,
    required this.details,
  });

  factory SmAuditLogItem.fromJson(Map<String, dynamic> json) {
    return SmAuditLogItem(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      action: json['action']?.toString() ?? 'Action Logged',
      user: json['user']?.toString() ?? 'System User',
      timestamp: json['timestamp']?.toString() ?? '',
      details: json['details']?.toString() ?? '',
    );
  }
}

class SmArrearsItem {
  final int id;
  final String source; // 'checklist' or 'task'
  final String date;
  final String status;
  final String reason;

  const SmArrearsItem({
    required this.id,
    required this.source,
    required this.date,
    required this.status,
    required this.reason,
  });

  factory SmArrearsItem.fromJson(Map<String, dynamic> json) {
    return SmArrearsItem(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      source: json['source']?.toString() ?? 'item',
      date: json['date']?.toString() ?? '',
      status: json['status']?.toString() ?? 'open',
      reason: json['reason']?.toString() ?? '',
    );
  }

  bool get isChecklist => source.toLowerCase().contains('checklist');
  bool get isTask => source.toLowerCase().contains('task');
}

class SmAuditReviewResponse {
  final int totalAuditLogs;
  final List<SmAuditLogItem> auditLogs;
  final int totalArrears;
  final List<SmArrearsItem> arrears;

  const SmAuditReviewResponse({
    this.totalAuditLogs = 0,
    this.auditLogs = const [],
    this.totalArrears = 0,
    this.arrears = const [],
  });

  factory SmAuditReviewResponse.fromJson(Map<String, dynamic> json) {
    final logsList = <SmAuditLogItem>[];
    int logsTotal = 0;
    if (json['audit_logs'] is Map<String, dynamic>) {
      final al = json['audit_logs'] as Map<String, dynamic>;
      logsTotal = al['total'] is int ? al['total'] as int : int.tryParse(al['total']?.toString() ?? '') ?? 0;
      if (al['logs'] is List) {
        for (final l in al['logs']) {
          if (l is Map<String, dynamic>) {
            logsList.add(SmAuditLogItem.fromJson(l));
          }
        }
      }
    }

    final arrearsList = <SmArrearsItem>[];
    int arrTotal = 0;
    if (json['arrears'] is Map<String, dynamic>) {
      final ar = json['arrears'] as Map<String, dynamic>;
      arrTotal = ar['total'] is int ? ar['total'] as int : int.tryParse(ar['total']?.toString() ?? '') ?? 0;
      if (ar['items'] is List) {
        for (final item in ar['items']) {
          if (item is Map<String, dynamic>) {
            arrearsList.add(SmArrearsItem.fromJson(item));
          }
        }
      }
    }

    return SmAuditReviewResponse(
      totalAuditLogs: logsTotal > 0 ? logsTotal : logsList.length,
      auditLogs: logsList,
      totalArrears: arrTotal > 0 ? arrTotal : arrearsList.length,
      arrears: arrearsList,
    );
  }
}
