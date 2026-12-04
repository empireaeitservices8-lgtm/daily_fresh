import 'dart:convert';
import 'package:dio/dio.dart';
import '../api_endpoints/api_endpoints.dart';
import '../models/checklist_model.dart';
import '../models/sm_hub_models.dart';
import '../models/task_model.dart';
import '../services/app_logger.dart';
import '../services/dio_client.dart';

abstract class ISmRepository {
  Future<Map<String, dynamic>?> fetchDashboardSummary();
  Future<Map<String, dynamic>?> fetchStoreManagerDashboard();
  Future<List<TaskItem>> fetchBranchTasks({String? status, String? level, String? scope});
  Future<List<TaskItem>> fetchTasksPendingQueue();
  Future<Map<String, dynamic>> delegateTask(Map<String, dynamic> data);
  Future<bool> acknowledgeTask({required dynamic taskId, required dynamic assignedTo});
  Future<TaskItem?> updateTask(dynamic taskId, Map<String, dynamic> patchData);
  Future<TaskItem?> closeTask({required dynamic taskId, required String closureNote});
  Future<List<ChecklistItem>> fetchChecklists({String? tab});
  Future<List<Map<String, dynamic>>> fetchArrearsList();
  Future<bool> requestArrearsOverride({required String arrearsId, required String reason});
  Future<List<Map<String, dynamic>>> fetchBranchStaff({int? branchId, int? departmentId});
  Future<Map<String, dynamic>?> createStaffUser(Map<String, dynamic> userData);
  Future<bool> submitTask({required dynamic taskId, required String details, List<String>? files});
  Future<bool> deleteTask(dynamic taskId);
  Future<SmEodReportsResponse> fetchEodReports();
  Future<SmAuditReviewResponse> fetchAuditReview();
}

/// Department / Store Manager (DM) Repository backed strictly by live APIs
class SmRepository implements ISmRepository {
  final DioClient _client;

  SmRepository({DioClient? client}) : _client = client ?? DioClient.instance;

  bool _isSuccessStatus(int? code) => code != null && code >= 200 && code < 300;

  List<Map<String, dynamic>> _extractMapList(dynamic data, [String? nestedKey]) {
    List raw = [];
    if (data is List) {
      raw = data;
    } else if (data is Map<String, dynamic>) {
      if (nestedKey != null && data[nestedKey] is List) {
        raw = data[nestedKey] as List;
      } else if (data['results'] is List) {
        raw = data['results'] as List;
      } else if (data['data'] is List) {
        raw = data['data'] as List;
      }
    }
    return raw.whereType<Map<String, dynamic>>().toList();
  }

  @override
  Future<Map<String, dynamic>?> fetchStoreManagerDashboard() async {
    try {
      final res = await _client.get(APIEndPoints.storeManagerDashboard);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        AppLogger.i('🏬 [DM REPOSITORY] Fetched ${APIEndPoints.storeManagerDashboard}');
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] fetchStoreManagerDashboard failed: $e');
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary() async {
    try {
      final response = await _client.get(APIEndPoints.dashboardSummary);
      if (_isSuccessStatus(response.statusCode) &&
          response.data is Map<String, dynamic>) {
        AppLogger.i('🏬 [DM REPOSITORY] Fetched DM dashboard summary from ${APIEndPoints.dashboardSummary}');
        return response.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] ${APIEndPoints.dashboardSummary} failed ($e), trying ${APIEndPoints.storeManagerDashboard}');
    }

    try {
      final smRes = await _client.get(APIEndPoints.storeManagerDashboard);
      if (_isSuccessStatus(smRes.statusCode) && smRes.data is Map<String, dynamic>) {
        AppLogger.i('🏬 [DM REPOSITORY] Fetched DM summary from ${APIEndPoints.storeManagerDashboard}');
        return smRes.data as Map<String, dynamic>;
      }
      throw DioException(
        requestOptions: smRes.requestOptions,
        response: smRes,
        message: 'Unexpected DM dashboard response: ${smRes.statusCode}',
      );
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] Dashboard summary fetch failed: $e');
      rethrow;
    }
  }

  @override
  Future<List<TaskItem>> fetchBranchTasks({
    String? status,
    String? level,
    String? scope,
  }) async {
    final endpoint = APIEndPoints.tasksFiltered(status: status, level: level, scope: scope);
    try {
      final response = await _client.get(endpoint);
      if (_isSuccessStatus(response.statusCode)) {
        final rawList = _extractMapList(response.data, 'tasks');
        final tasks = <TaskItem>[];
        for (final item in rawList) {
          final task = _mapJsonToTaskItem(item, status);
          if (task != null) tasks.add(task);
        }
        AppLogger.i('🏬 [DM REPOSITORY] Loaded ${tasks.length} tasks from $endpoint');
        return tasks;
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Unexpected tasks response: ${response.statusCode}',
      );
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] Tasks fetch error: $e');
      rethrow;
    }
  }

  @override
  Future<List<TaskItem>> fetchTasksPendingQueue() async {
    try {
      final response = await _client.get(APIEndPoints.tasksPendingQueue);
      if (_isSuccessStatus(response.statusCode)) {
        final rawList = _extractMapList(response.data, 'tasks');
        final tasks = <TaskItem>[];
        for (final item in rawList) {
          final task = _mapJsonToTaskItem(item, 'pending');
          if (task != null) tasks.add(task);
        }
        return tasks;
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] fetchTasksPendingQueue error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>> delegateTask(Map<String, dynamic> data) async {
    AppLogger.i('🚀 [DM REPOSITORY] Creating department task: ${data['name']}');
    try {
      final response = await _client.post(
        APIEndPoints.tasks,
        data: data,
      );

      if (_isSuccessStatus(response.statusCode)) {
        AppLogger.i('✅ [DM REPOSITORY] Task created successfully via Dio API');
        if (response.data is Map<String, dynamic>) {
          return response.data as Map<String, dynamic>;
        }
        return {'status': 'success', 'data': response.data};
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          message: 'Server error: ${response.statusCode}',
        );
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] Delegate task API error: $e');
      rethrow;
    }
  }

  @override
  Future<bool> acknowledgeTask({
    required dynamic taskId,
    required dynamic assignedTo,
  }) async {
    final cleanId = taskId.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    try {
      final response = await _client.post(
        APIEndPoints.acknowledgeTask(cleanId),
        data: {'assigned_to': assignedTo},
      );
      return _isSuccessStatus(response.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] acknowledgeTask error for #$cleanId: $e');
      return false;
    }
  }

  @override
  Future<TaskItem?> updateTask(dynamic taskId, Map<String, dynamic> patchData) async {
    final cleanId = taskId.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    try {
      final response = await _client.patch(APIEndPoints.updateTask(cleanId), data: patchData);
      if (_isSuccessStatus(response.statusCode) && response.data is Map<String, dynamic>) {
        return TaskItem.fromApiJson(response.data as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] updateTask error for #$cleanId: $e');
    }
    return null;
  }

  @override
  Future<TaskItem?> closeTask({
    required dynamic taskId,
    required String closureNote,
  }) async {
    final cleanId = taskId.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    try {
      final response = await _client.post(
        APIEndPoints.closeTask(cleanId),
        data: {'closure_note': closureNote},
      );
      if (_isSuccessStatus(response.statusCode) && response.data is Map<String, dynamic>) {
        return TaskItem.fromApiJson(response.data as Map<String, dynamic>, defaultStatus: TaskStatus.completed);
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] closeTask error for #$cleanId: $e');
    }
    return null;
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
      if (files != null && files.isNotEmpty) 'files': files,
      'status': 'completed',
    };
    try {
      final response = await _client.post(endpoint, data: payload);
      return _isSuccessStatus(response.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] submitTask error: $e');
      return false;
    }
  }

  @override
  Future<bool> deleteTask(dynamic taskId) async {
    final cleanId = taskId.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    final endpoint = APIEndPoints.deleteTask(cleanId);
    AppLogger.i('🗑️ [DM REPOSITORY] Deleting department task #$cleanId via $endpoint');
    try {
      final response = await _client.delete(endpoint);
      return _isSuccessStatus(response.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] deleteTask error for #$cleanId: $e');
      return false;
    }
  }

  @override
  Future<List<ChecklistItem>> fetchChecklists({String? tab}) async {
    final endpoint = tab == 'completed'
        ? APIEndPoints.completedChecklists
        : (tab == 'pending' ? APIEndPoints.pendingChecklists : APIEndPoints.checklists);

    try {
      final response = await _client.get(endpoint);
      if (_isSuccessStatus(response.statusCode)) {
        final rawList = _extractMapList(response.data);
        final items = <ChecklistItem>[];
        for (final item in rawList) {
          final chk = _mapJsonToChecklist(item);
          if (chk != null) items.add(chk);
        }
        return items;
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] Checklists fetch failed: $e');
    }
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchArrearsList() async {
    try {
      final response = await _client.get(APIEndPoints.arrears);
      if (_isSuccessStatus(response.statusCode)) {
        return _extractMapList(response.data);
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] Arrears fetch failed: $e');
    }
    return [];
  }

  @override
  Future<bool> requestArrearsOverride({required String arrearsId, required String reason}) async {
    final cleanId = arrearsId.replaceAll('arr-', '');
    final endpoint = APIEndPoints.requestArrearsOverride(cleanId);
    AppLogger.i('🚀 [DM REPOSITORY] Requesting arrears override for #$cleanId');
    try {
      final response = await _client.post(
        endpoint,
        data: {'reason': reason},
      );
      return _isSuccessStatus(response.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] Arrears override request error: $e');
      return false;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> fetchBranchStaff({
    int? branchId,
    int? departmentId,
  }) async {
    try {
      final response = await _client.get(APIEndPoints.users);
      if (_isSuccessStatus(response.statusCode)) {
        final list = _extractMapList(response.data);
        AppLogger.i('🏬 [DM REPOSITORY] Loaded ${list.length} users from ${APIEndPoints.users}');
        return list;
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] ${APIEndPoints.users} failed ($e), trying assignable_users');
    }

    try {
      final response = await _client.get(
        APIEndPoints.assignableUsers(branch: branchId, department: departmentId),
      );
      if (_isSuccessStatus(response.statusCode)) {
        return _extractMapList(response.data);
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] fetchBranchStaff error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> createStaffUser(Map<String, dynamic> userData) async {
    try {
      final res = await _client.post(APIEndPoints.users, data: userData);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [DM REPOSITORY] createStaffUser error: $e');
    }
    return null;
  }

  TaskItem? _mapJsonToTaskItem(Map<String, dynamic> json, String? requestedStatus) {
    try {
      TaskStatus defaultStatus = TaskStatus.pending;
      final req = requestedStatus?.toLowerCase() ?? '';
      if (req.contains('comp') || req.contains('subm') || req.contains('clos')) {
        defaultStatus = TaskStatus.completed;
      } else if (req.contains('prog')) {
        defaultStatus = TaskStatus.inProgress;
      } else if (req.contains('over') || req.contains('arrear')) {
        defaultStatus = TaskStatus.overdue;
      }
      return TaskItem.fromApiJson(json, defaultStatus: defaultStatus);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<SmEodReportsResponse> fetchEodReports() async {
    AppLogger.i('📡 [SM REPOSITORY] Fetching EOD reports from ${APIEndPoints.storeManagerEodReports}');
    try {
      final response = await _client.get(APIEndPoints.storeManagerEodReports);
      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        dynamic data = response.data;
        if (data is String) {
          try {
            data = jsonDecode(data);
          } catch (_) {}
        }
        if (data is Map<String, dynamic>) {
          AppLogger.i('🏬 [SM REPOSITORY] Successfully fetched EOD reports: ${data['total_reports'] ?? 0} items');
          return SmEodReportsResponse.fromJson(data);
        }
      }
    } on DioException catch (e) {
      AppLogger.w('⚠️ [SM REPOSITORY] EOD reports fetch failed (${e.message}).');
    } catch (e) {
      AppLogger.w('⚠️ [SM REPOSITORY] Unexpected error in EOD reports: $e');
    }

    return const SmEodReportsResponse(
      cutoffTime: '13:00',
      totalReports: 0,
      reports: [],
    );
  }

  @override
  Future<SmAuditReviewResponse> fetchAuditReview() async {
    AppLogger.i('📡 [SM REPOSITORY] Fetching Audit & Review from ${APIEndPoints.storeManagerAuditReview}');
    try {
      final response = await _client.get(APIEndPoints.storeManagerAuditReview);
      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        dynamic data = response.data;
        if (data is String) {
          try {
            data = jsonDecode(data);
          } catch (_) {}
        }
        if (data is Map<String, dynamic>) {
          AppLogger.i('🏬 [SM REPOSITORY] Successfully fetched Audit Review data');
          return SmAuditReviewResponse.fromJson(data);
        }
      }
    } on DioException catch (e) {
      AppLogger.w('⚠️ [SM REPOSITORY] Audit review fetch failed (${e.message}).');
    } catch (e) {
      AppLogger.w('⚠️ [SM REPOSITORY] Unexpected error in Audit Review: $e');
    }

    return const SmAuditReviewResponse(
      totalAuditLogs: 0,
      auditLogs: [],
      totalArrears: 0,
      arrears: [],
    );
  }

  ChecklistItem? _mapJsonToChecklist(Map<String, dynamic> json) {
    try {
      final id = json['id']?.toString() ?? 'chk-1';
      final title = json['title'] ?? json['name'] ?? 'Daily SOP Checklist';
      final section = json['department_name'] ?? json['section'] ?? 'Operations';
      final statusStr = (json['status'] ?? 'pending').toString().toLowerCase();

      ChecklistStatus status = ChecklistStatus.pending;
      if (statusStr.contains('comp')) {
        status = ChecklistStatus.completed;
      } else if (statusStr.contains('arr') || statusStr.contains('overdue')) {
        status = ChecklistStatus.arears;
      }

      return ChecklistItem(
        id: id,
        title: title,
        section: section,
        dueTime: json['due_time'] ?? '01:00 PM',
        status: status,
        description: json['description'] ?? 'Standard Operating Procedure checklist.',
      );
    } catch (_) {
      return null;
    }
  }
}

