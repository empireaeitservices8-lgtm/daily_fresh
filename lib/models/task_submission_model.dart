/// Task Submission (Module A) Models
/// Postman Collection: Task Submission API Collection
/// POST /api/v1/staff/task-submission/{id}/
library;

class TaskSubmissionPayload {
  final int skuCountChecked;
  final bool discrepancyFound;
  final String challengesNotes;
  final String actionsTaken;

  TaskSubmissionPayload({
    required this.skuCountChecked,
    required this.discrepancyFound,
    required this.challengesNotes,
    required this.actionsTaken,
  });

  Map<String, dynamic> toJson() => {
        'sku_count_checked': skuCountChecked,
        'discrepancy_found': discrepancyFound,
        'challenges_notes': challengesNotes,
        'actions_taken': actionsTaken,
      };
}

class TaskSubmissionResponse {
  final int id;
  final int taskId;
  final String taskName;
  final String status;
  final String message;

  TaskSubmissionResponse({
    required this.id,
    required this.taskId,
    required this.taskName,
    required this.status,
    required this.message,
  });

  factory TaskSubmissionResponse.fromJson(Map<String, dynamic> json) {
    return TaskSubmissionResponse(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '1') ?? 1,
      taskId: json['task_id'] is int
          ? json['task_id'] as int
          : int.tryParse(json['task_id']?.toString() ?? '1') ?? 1,
      taskName: json['task_name']?.toString() ?? '',
      status: json['status']?.toString() ?? 'submitted',
      message: json['message']?.toString() ?? 'Task submitted successfully',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'task_id': taskId,
        'task_name': taskName,
        'status': status,
        'message': message,
      };
}
