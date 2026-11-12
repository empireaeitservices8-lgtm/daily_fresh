import 'package:dio/dio.dart';
import '../api_endpoints/api_endpoints.dart';
import '../models/operations_model.dart';
import '../models/task_model.dart';
import '../services/app_logger.dart';
import '../services/dio_client.dart';

abstract class IGmRepository {
  Future<Map<String, dynamic>> fetchDashboardSummary();
  Future<List<TaskItem>> fetchTasks({String? status, String? level});
  Future<TaskItem?> fetchTaskDetails(dynamic id);
  Future<Map<String, dynamic>> createTask(Map<String, dynamic> taskData);
  Future<List<GmBranchInfo>> fetchBranches();
  Future<List<GmDepartmentInfo>> fetchDepartments();
  Future<List<GmDailyReportSubmissionItem>> fetchDailyReports({int? branch, String? status});
  Future<List<GmSectionDisplayItem>> fetchSectionArrangements({int? branch, String? status});
  Future<List<GmRegisterSubmissionItem>> fetchSectionRegisters({int? branch, dynamic registerType});
  Future<bool> submitTask({required dynamic taskId, required String details, List<String>? files});
  Future<bool> deleteTask(dynamic taskId);
}

/// Corporate GM Repository with Dio Client and graceful offline fallback
class GmRepository implements IGmRepository {
  final DioClient _client;

  GmRepository({DioClient? client}) : _client = client ?? DioClient.instance;

  @override
  Future<Map<String, dynamic>> fetchDashboardSummary() async {
    try {
      final response = await _client.get(APIEndPoints.dashboardSummary);
      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        if (response.data is Map<String, dynamic>) {
          AppLogger.i('🏢 [GM REPOSITORY] Successfully fetched dashboard summary from API');
          return response.data as Map<String, dynamic>;
        }
      }
    } on DioException catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Dashboard summary fetch failed (${e.message}). Using offline fallback.');
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Unexpected error in summary: $e');
    }

    // Graceful Enterprise Offline Fallback Data matching GET /dashboard/summary/ schema
    return {
      'overall_overview': {
        'regional_branches': {'count': 1, 'status': 'Active'},
        'sop_departments': {'count': 0, 'status': 'Needs Attention'},
        'staff_on_duty': {'count': 8, 'status': 'Roster'},
        'compliance_rate': {'percentage': 50, 'status': 'At Risk'}
      },
      'operational_task_pipeline': {
        'total': 13,
        'pending': 8,
        'in_progress': 0,
        'completed': 5,
        'overdue': 0
      },
      'delegated_tasks_pipeline': {
        'total': 2
      },
      'total_branches': 1,
      'total_departments': 0,
      'total_staff': 8,
      'total_tasks': 13,
      'pending_tasks': 8,
      'in_progress_tasks': 0,
      'completed_tasks': 5,
      'overdue_tasks': 0,
      'compliance_rate': 0.50,
      'source': 'offline_fallback',
    };
  }

  @override
  Future<List<TaskItem>> fetchTasks({String? status, String? level}) async {
    final endpoint = APIEndPoints.tasksFiltered(status: status, level: level);
    try {
      final response = await _client.get(endpoint);
      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        final data = response.data;
        List rawList = [];
        if (data is Map<String, dynamic>) {
          if (data['results'] is List) {
            rawList = data['results'] as List;
          } else if (data['data'] is List) {
            rawList = data['data'] as List;
          } else if (data['tasks'] is List) {
            rawList = data['tasks'] as List;
          }
        } else if (data is List) {
          rawList = data;
        }

        final tasks = <TaskItem>[];
        for (final item in rawList) {
          if (item is Map<String, dynamic>) {
            final task = _mapJsonToTaskItem(item, status);
            if (task != null) tasks.add(task);
          }
        }
        AppLogger.i('🏢 [GM REPOSITORY] Loaded ${tasks.length} tasks from $endpoint');
        return tasks;
      }
    } on DioException catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Tasks fetch failed (${e.message}). Falling back to local data.');
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Tasks fetch error: $e');
    }

    // Fallback: return empty list so UI can handle empty or use local state
    return [];
  }

  @override
  Future<TaskItem?> fetchTaskDetails(dynamic id) async {
    final cleanId = id.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    final endpoint = APIEndPoints.taskDetails(cleanId);
    try {
      final response = await _client.get(endpoint);
      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        final data = response.data;
        Map<String, dynamic>? itemMap;
        if (data is Map<String, dynamic>) {
          if (data['data'] is Map<String, dynamic>) {
            itemMap = data['data'] as Map<String, dynamic>;
          } else if (data['results'] is List && (data['results'] as List).isNotEmpty) {
            itemMap = (data['results'] as List).first as Map<String, dynamic>;
          } else {
            itemMap = data;
          }
        }
        if (itemMap != null) {
          return _mapJsonToTaskItem(itemMap, null);
        }
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Task details fetch error for #$cleanId: $e');
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>> createTask(Map<String, dynamic> taskData) async {
    AppLogger.i('🚀 [GM REPOSITORY] Creating task: ${taskData['name']}');
    try {
      final response = await _client.post(
        APIEndPoints.tasks,
        data: taskData,
      );

      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        AppLogger.i('✅ [GM REPOSITORY] Task created successfully');
        if (response.data is Map<String, dynamic>) {
          return response.data as Map<String, dynamic>;
        }
        return {'status': 'success', 'data': response.data};
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          message: 'Server returned error status: ${response.statusCode}',
        );
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Create task API error: $e');
      rethrow;
    }
  }

  @override
  Future<bool> submitTask({
    required dynamic taskId,
    required String details,
    List<String>? files,
  }) async {
    final cleanId = taskId.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    final endpoint = APIEndPoints.submitTask(cleanId);
    final payload = {
      'details': details,
      'files': files ?? [
        '/media/task1_photo1.jpg',
        '/media/task1_photo2.jpg',
      ],
      'status': 'completed',
    };
    try {
      final response = await _client.post(endpoint, data: payload);
      return response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300;
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] submitTask error: $e');
      return false;
    }
  }

  @override
  Future<bool> deleteTask(dynamic taskId) async {
    final cleanId = taskId.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    final endpoint = APIEndPoints.deleteTask(cleanId);
    AppLogger.i('🗑️ [GM REPOSITORY] Deleting task #$cleanId from API via $endpoint');
    try {
      final response = await _client.delete(endpoint);
      return response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300;
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] deleteTask error for #$cleanId: $e');
      return false;
    }
  }

  @override
  Future<List<GmBranchInfo>> fetchBranches() async {
    try {
      final response = await _client.get(APIEndPoints.monitoringBranchOverview);
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        List rawList = [];
        if (data is Map<String, dynamic> && data['branches'] is List) {
          rawList = data['branches'] as List;
        } else if (data is List) {
          rawList = data;
        }
        final branches = <GmBranchInfo>[];
        for (final item in rawList) {
          if (item is Map<String, dynamic>) {
            branches.add(GmBranchInfo.fromApiJson(item));
          }
        }
        AppLogger.i(
            '🏢 [GM REPOSITORY] Loaded ${branches.length} branches from ${APIEndPoints.monitoringBranchOverview}');
        return branches;
      }
    } on DioException catch (e) {
      AppLogger.w(
          '⚠️ [GM REPOSITORY] fetchBranches failed (${e.message}). Using offline fallback.');
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchBranches unexpected error: $e');
    }
    return GmBranchInfo.defaultBranches;
  }

  @override
  Future<List<GmDepartmentInfo>> fetchDepartments() async {
    try {
      final response = await _client.get(APIEndPoints.monitoringDepartmentSop);
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        List rawList = [];
        if (data is Map<String, dynamic> && data['departments'] is List) {
          rawList = data['departments'] as List;
        } else if (data is List) {
          rawList = data;
        }
        final depts = <GmDepartmentInfo>[];
        for (final item in rawList) {
          if (item is Map<String, dynamic>) {
            depts.add(GmDepartmentInfo.fromApiJson(item));
          }
        }
        AppLogger.i(
            '🏢 [GM REPOSITORY] Loaded ${depts.length} departments from ${APIEndPoints.monitoringDepartmentSop}');
        return depts;
      }
    } on DioException catch (e) {
      AppLogger.w(
          '⚠️ [GM REPOSITORY] fetchDepartments failed (${e.message}). Using offline fallback.');
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchDepartments unexpected error: $e');
    }
    return GmDepartmentInfo.defaultDepartments;
  }

  @override
  Future<List<GmDailyReportSubmissionItem>> fetchDailyReports({
    int? branch,
    String? status,
  }) async {
    final endpoint = APIEndPoints.monitoringDailyOperations(
      branch: branch,
      status: status,
    );
    try {
      final response = await _client.get(endpoint);
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        List rawList = [];
        if (data is Map<String, dynamic> && data['reports'] is List) {
          rawList = data['reports'] as List;
        } else if (data is List) {
          rawList = data;
        }
        if (rawList.isNotEmpty) {
          final reports = <GmDailyReportSubmissionItem>[];
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              reports.add(GmDailyReportSubmissionItem.fromApiJson(item));
            }
          }
          AppLogger.i(
              '🏢 [GM REPOSITORY] Loaded ${reports.length} daily reports from $endpoint');
          return reports;
        }
      }
    } on DioException catch (e) {
      AppLogger.w(
          '⚠️ [GM REPOSITORY] fetchDailyReports failed (${e.message}). Using offline fallback.');
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchDailyReports error: $e');
    }
    return [];
  }

  @override
  Future<List<GmSectionDisplayItem>> fetchSectionArrangements({
    int? branch,
    String? status,
  }) async {
    final endpoint = APIEndPoints.monitoringSectionArrangement(
      branch: branch,
      status: status,
    );
    try {
      final response = await _client.get(endpoint);
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        List rawList = [];
        if (data is Map<String, dynamic> && data['sections'] is List) {
          rawList = data['sections'] as List;
        } else if (data is List) {
          rawList = data;
        }
        if (rawList.isNotEmpty) {
          final sections = <GmSectionDisplayItem>[];
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              sections.add(GmSectionDisplayItem.fromApiJson(item));
            }
          }
          AppLogger.i(
              '🏢 [GM REPOSITORY] Loaded ${sections.length} section arrangements from $endpoint');
          return sections;
        }
      }
    } on DioException catch (e) {
      AppLogger.w(
          '⚠️ [GM REPOSITORY] fetchSectionArrangements failed (${e.message}). Using offline fallback.');
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchSectionArrangements error: $e');
    }
    return [];
  }

  @override
  Future<List<GmRegisterSubmissionItem>> fetchSectionRegisters({
    int? branch,
    dynamic registerType,
  }) async {
    final endpoint = APIEndPoints.monitoringSectionRegisters(
      branch: branch,
      registerType: registerType,
    );
    try {
      final response = await _client.get(endpoint);
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        List rawList = [];
        if (data is Map<String, dynamic> && data['registers'] is List) {
          rawList = data['registers'] as List;
        } else if (data is List) {
          rawList = data;
        }
        if (rawList.isNotEmpty) {
          final registers = <GmRegisterSubmissionItem>[];
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              registers.add(GmRegisterSubmissionItem.fromApiJson(item));
            }
          }
          AppLogger.i(
              '🏢 [GM REPOSITORY] Loaded ${registers.length} section registers from $endpoint');
          return registers;
        }
      }
    } on DioException catch (e) {
      AppLogger.w(
          '⚠️ [GM REPOSITORY] fetchSectionRegisters failed (${e.message}). Using offline fallback.');
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchSectionRegisters error: $e');
    }
    return [];
  }

  TaskItem? _mapJsonToTaskItem(Map<String, dynamic> json, String? requestedStatus) {
    try {
      final int rawId = json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 1;
      final String rawName = json['name'] ?? 'Assigned Store Task';
      final String details = json['details'] ?? '';
      final String branchName = json['branch_name'] ?? json['branch_code'] ?? 'Branch ${json['branch'] ?? '1'}';
      final String deptName = json['department_name'] ?? 'General Store';
      final String levelStr = (json['level'] ?? 'mid_level').toString().toLowerCase();

      String executionLevel = 'Mid-Level';
      if (levelStr.contains('high')) {
        executionLevel = 'High-Level';
      } else if (levelStr.contains('lower') || levelStr.contains('low')) {
        executionLevel = 'Lower-Level';
      }

      final String statusStr = (json['status'] ?? requestedStatus ?? 'pending').toString().toLowerCase();
      TaskStatus status = TaskStatus.pending;
      if (statusStr.contains('comp') || statusStr.contains('subm')) {
        status = TaskStatus.completed;
      } else if (statusStr.contains('prog')) {
        status = TaskStatus.inProgress;
      } else if (statusStr.contains('over')) {
        status = TaskStatus.overdue;
      }

      DateTime createdDate = DateTime.now();
      if (json['created_at'] != null) {
        createdDate = DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now();
      }

      DateTime deadline = createdDate.add(const Duration(days: 3));
      if (json['deadline'] != null) {
        deadline = DateTime.tryParse(json['deadline'].toString()) ?? deadline;
      }

      DateTime targetDate = createdDate.add(const Duration(days: 1));
      if (json['target_date'] != null) {
        targetDate = DateTime.tryParse(json['target_date'].toString()) ?? targetDate;
      }

      String assignedTo = 'Store Staff';
      if (json['assigned_to_name'] != null && json['assigned_to_name'].toString().isNotEmpty) {
        assignedTo = json['assigned_to_name'].toString();
      } else if (json['assignments'] is List && (json['assignments'] as List).isNotEmpty) {
        final first = (json['assignments'] as List).first;
        if (first is Map && first['assignee_name'] != null) {
          assignedTo = first['assignee_name'].toString();
        }
      }

      String assignedBy = 'Alexander Wright (GM)';
      if (json['created_by_name'] != null && json['created_by_name'].toString().isNotEmpty) {
        assignedBy = '${json['created_by_name']} (HQ)';
      }

      return TaskItem(
        id: 'api-task-$rawId',
        rawId: rawId,
        title: rawName,
        time: '${createdDate.hour.toString().padLeft(2, '0')}:${createdDate.minute.toString().padLeft(2, '0')}',
        priority: executionLevel == 'High-Level' ? TaskPriority.high : TaskPriority.medium,
        status: status,
        description: details.isNotEmpty ? details : 'Store operation task assigned via GM HQ Portal.',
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
        branchId: json['branch'] is int ? json['branch'] : null,
        branchCode: json['branch_code']?.toString(),
        departmentId: json['department'] is int ? json['department'] : null,
        syncStatus: SyncStatus.synced,
      );
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Failed to parse task item: $e');
      return null;
    }
  }
}

