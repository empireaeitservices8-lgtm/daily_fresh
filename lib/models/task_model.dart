enum TaskPriority { high, medium, low }

enum TaskStatus {
  pending,
  inProgress,
  completed,
  overdue,
  submitted,
}

extension TaskStatusX on TaskStatus {
  String get label {
    switch (this) {
      case TaskStatus.pending:
        return 'Pending';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.completed:
      case TaskStatus.submitted:
        return 'Completed';
      case TaskStatus.overdue:
        return 'Overdue';
    }
  }

  bool get isCompleted => this == TaskStatus.completed || this == TaskStatus.submitted;
}

enum SyncStatus { synced, pendingSync, failed }

class TaskItem {
  final String id;
  final String title;
  String time;
  final TaskPriority priority;
  TaskStatus status;
  final String description;
  final String branch;
  final String department;
  final DateTime createdDate;
  final DateTime targetExecutionDate;
  final DateTime deadline;
  String submitterName;
  String assignedTo;
  String assignedBy;
  String executionLevel; // 'High-Level', 'Mid-Level', 'Lower-Level'
  String branchLocation;
  int? skuCount;
  bool? discrepancyFound;
  String? discrepancyDetails;
  String? actionsTaken;
  List<String> photoUrls;
  List<String> attachedFiles;
  DateTime? submittedAt;
  final String category;
  SyncStatus syncStatus;
  int? rawId;
  int? branchId;
  String? branchCode;
  int? departmentId;
  int? assignedToId;
  bool requiresDmAcknowledgement;
  bool dmAcknowledged;
  String? closedBy;
  DateTime? closedAt;
  String? closureNote;
  double? executionVarianceHours;
  double? executionVarianceDays;
  String? executionSpeedLabel;
  List<Map<String, dynamic>>? assignments;

  TaskItem({
    required this.id,
    required this.title,
    required this.time,
    required this.priority,
    this.status = TaskStatus.pending,
    required this.description,
    this.branch = '',
    String? department,
    DateTime? createdDate,
    DateTime? targetExecutionDate,
    DateTime? deadline,
    this.submitterName = '',
    String? assignedTo,
    this.assignedBy = '',
    this.executionLevel = 'Mid-Level',
    this.branchLocation = '',
    this.skuCount,
    this.discrepancyFound,
    this.discrepancyDetails,
    this.actionsTaken,
    List<String>? photoUrls,
    List<String>? attachedFiles,
    this.submittedAt,
    this.category = 'General Operations',
    this.syncStatus = SyncStatus.synced,
    this.rawId,
    this.branchId,
    this.branchCode,
    this.departmentId,
    this.assignedToId,
    this.requiresDmAcknowledgement = false,
    this.dmAcknowledged = false,
    this.closedBy,
    this.closedAt,
    this.closureNote,
    this.executionVarianceHours,
    this.executionVarianceDays,
    this.executionSpeedLabel,
    this.assignments,
  })  : assignedTo = assignedTo ?? submitterName,
        department = department ?? category,
        createdDate = createdDate ?? DateTime.now().subtract(const Duration(days: 1)),
        targetExecutionDate = targetExecutionDate ?? DateTime.now(),
        deadline = deadline ?? (targetExecutionDate ?? DateTime.now()).add(const Duration(hours: 2)),
        photoUrls = photoUrls ?? [],
        attachedFiles = attachedFiles ?? [];

  /// Parse Task response directly from backend /tasks/ API endpoint
  factory TaskItem.fromApiJson(Map<String, dynamic> json, {TaskStatus defaultStatus = TaskStatus.pending}) {
    final int rawId = json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '1') ?? 1;
    final String rawName = json['name']?.toString() ?? 'Assigned Store Task';
    final String details = json['details']?.toString() ?? '';
    final String branchName = json['branch_name']?.toString() ?? json['branch_code']?.toString() ?? 'Branch ${json['branch'] ?? '1'}';
    final String deptName = json['department_name']?.toString() ?? 'General Store';
    final String levelStr = (json['level'] ?? 'mid_level').toString().toLowerCase();

    String executionLevel = 'Mid-Level';
    TaskPriority priority = TaskPriority.medium;
    if (levelStr.contains('high')) {
      executionLevel = 'High-Level';
      priority = TaskPriority.high;
    } else if (levelStr.contains('lower') || levelStr.contains('low')) {
      executionLevel = 'Lower-Level';
      priority = TaskPriority.low;
    }

    final String statusStr = (json['status'] ?? '').toString().toLowerCase();
    TaskStatus status = defaultStatus;
    if (statusStr.contains('comp') || statusStr.contains('subm') || statusStr.contains('clos')) {
      status = TaskStatus.completed;
    } else if (statusStr.contains('prog')) {
      status = TaskStatus.inProgress;
    } else if (statusStr.contains('over') || statusStr.contains('arrear')) {
      status = TaskStatus.overdue;
    } else if (statusStr.contains('pend')) {
      status = TaskStatus.pending;
    }

    DateTime createdDate = DateTime.now();
    if (json['created_at'] != null) {
      createdDate = DateTime.tryParse(json['created_at'].toString())?.toLocal() ?? DateTime.now();
    }

    DateTime targetDate = createdDate.add(const Duration(days: 1));
    if (json['target_date'] != null) {
      targetDate = DateTime.tryParse(json['target_date'].toString())?.toLocal() ?? targetDate;
    }

    DateTime deadline = targetDate.add(const Duration(hours: 4));
    if (json['deadline'] != null) {
      deadline = DateTime.tryParse(json['deadline'].toString())?.toLocal() ?? deadline;
    }

    String assignedTo = (json['assigned_to_name'] ?? '').toString().trim();
    if (assignedTo.isEmpty && json['assignments'] is List && (json['assignments'] as List).isNotEmpty) {
      final first = (json['assignments'] as List).first;
      if (first is Map && first['assignee_name'] != null) {
        assignedTo = first['assignee_name'].toString();
      }
    }
    if (assignedTo.isEmpty) {
      assignedTo = 'Store Staff';
    }

    String assignedBy = 'General Manager (HQ)';
    if (json['created_by_name'] != null && json['created_by_name'].toString().isNotEmpty) {
      assignedBy = '${json['created_by_name']} (HQ)';
    }

    final int? branchId = json['branch'] is int ? json['branch'] as int : int.tryParse(json['branch']?.toString() ?? '');
    final String? branchCode = json['branch_code']?.toString();
    final int? departmentId = json['department'] is int ? json['department'] as int : int.tryParse(json['department']?.toString() ?? '');
    final int? assignedToId = json['assigned_to'] is int ? json['assigned_to'] as int : int.tryParse(json['assigned_to']?.toString() ?? '');

    // Submission & GM closure lifecycle fields
    DateTime? submittedAt;
    String? submissionDetails;
    List<String> submissionFiles = [];
    if (json['submission'] is Map<String, dynamic>) {
      final sub = json['submission'] as Map<String, dynamic>;
      if (sub['submitted_at'] != null) {
        submittedAt = DateTime.tryParse(sub['submitted_at'].toString())?.toLocal();
      }
      if (sub['details'] != null) {
        submissionDetails = sub['details'].toString();
      }
      if (sub['files'] is List) {
        submissionFiles = List<String>.from((sub['files'] as List).map((f) => f.toString()));
      }
    } else if (json['submitted_at'] != null) {
      submittedAt = DateTime.tryParse(json['submitted_at'].toString())?.toLocal();
    }

    final DateTime? closedAt = json['closed_at'] != null
        ? DateTime.tryParse(json['closed_at'].toString())?.toLocal()
        : null;

    final hour = deadline.hour % 12 == 0 ? 12 : deadline.hour % 12;
    final minute = deadline.minute.toString().padLeft(2, '0');
    final ampm = deadline.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:$minute $ampm';

    return TaskItem(
      id: 'api-task-$rawId',
      rawId: rawId,
      title: rawName,
      time: timeStr,
      priority: priority,
      status: status,
      description: details.isNotEmpty ? details : 'Store operation task assigned via Portal.',
      branch: branchName,
      branchLocation: branchName,
      department: deptName,
      category: deptName,
      createdDate: createdDate,
      targetExecutionDate: targetDate,
      deadline: deadline,
      submitterName: assignedTo,
      assignedTo: assignedTo,
      assignedBy: assignedBy,
      executionLevel: executionLevel,
      branchId: branchId,
      branchCode: branchCode,
      departmentId: departmentId,
      assignedToId: assignedToId,
      actionsTaken: submissionDetails ?? json['actions_taken']?.toString(),
      photoUrls: submissionFiles,
      submittedAt: submittedAt,
      requiresDmAcknowledgement: json['requires_dm_acknowledgement'] == true,
      dmAcknowledged: json['dm_acknowledged'] == true,
      closedBy: json['closed_by_name']?.toString() ?? json['closed_by']?.toString(),
      closedAt: closedAt,
      closureNote: json['closure_note']?.toString(),
      executionVarianceHours: (json['execution_variance_hours'] as num?)?.toDouble(),
      executionVarianceDays: (json['execution_variance_days'] as num?)?.toDouble(),
      executionSpeedLabel: json['execution_speed_label']?.toString(),
      syncStatus: SyncStatus.synced,
    );
  }

  TaskItem copyWith({
    String? id,
    String? title,
    String? time,
    TaskPriority? priority,
    TaskStatus? status,
    String? description,
    String? branch,
    String? department,
    DateTime? createdDate,
    DateTime? targetExecutionDate,
    DateTime? deadline,
    String? submitterName,
    String? assignedTo,
    String? assignedBy,
    String? executionLevel,
    String? branchLocation,
    int? skuCount,
    bool? discrepancyFound,
    String? discrepancyDetails,
    String? actionsTaken,
    List<String>? photoUrls,
    List<String>? attachedFiles,
    DateTime? submittedAt,
    String? category,
    SyncStatus? syncStatus,
    int? rawId,
    int? branchId,
    String? branchCode,
    int? departmentId,
    int? assignedToId,
    bool? requiresDmAcknowledgement,
    bool? dmAcknowledged,
    String? closedBy,
    DateTime? closedAt,
    String? closureNote,
    double? executionVarianceHours,
    double? executionVarianceDays,
    String? executionSpeedLabel,
    List<Map<String, dynamic>>? assignments,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      time: time ?? this.time,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      description: description ?? this.description,
      branch: branch ?? this.branch,
      department: department ?? this.department,
      createdDate: createdDate ?? this.createdDate,
      targetExecutionDate: targetExecutionDate ?? this.targetExecutionDate,
      deadline: deadline ?? this.deadline,
      submitterName: submitterName ?? this.submitterName,
      assignedTo: assignedTo ?? this.assignedTo,
      assignedBy: assignedBy ?? this.assignedBy,
      executionLevel: executionLevel ?? this.executionLevel,
      branchLocation: branchLocation ?? this.branchLocation,
      skuCount: skuCount ?? this.skuCount,
      discrepancyFound: discrepancyFound ?? this.discrepancyFound,
      discrepancyDetails: discrepancyDetails ?? this.discrepancyDetails,
      actionsTaken: actionsTaken ?? this.actionsTaken,
      photoUrls: photoUrls ?? List.from(this.photoUrls),
      attachedFiles: attachedFiles ?? List.from(this.attachedFiles),
      submittedAt: submittedAt ?? this.submittedAt,
      category: category ?? this.category,
      syncStatus: syncStatus ?? this.syncStatus,
      rawId: rawId ?? this.rawId,
      branchId: branchId ?? this.branchId,
      branchCode: branchCode ?? this.branchCode,
      departmentId: departmentId ?? this.departmentId,
      assignedToId: assignedToId ?? this.assignedToId,
      requiresDmAcknowledgement: requiresDmAcknowledgement ?? this.requiresDmAcknowledgement,
      dmAcknowledged: dmAcknowledged ?? this.dmAcknowledged,
      closedBy: closedBy ?? this.closedBy,
      closedAt: closedAt ?? this.closedAt,
      closureNote: closureNote ?? this.closureNote,
      executionVarianceHours: executionVarianceHours ?? this.executionVarianceHours,
      executionVarianceDays: executionVarianceDays ?? this.executionVarianceDays,
      executionSpeedLabel: executionSpeedLabel ?? this.executionSpeedLabel,
      assignments: assignments ?? this.assignments,
    );
  }
}
