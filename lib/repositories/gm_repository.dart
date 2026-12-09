import 'package:dio/dio.dart';
import '../api_endpoints/api_endpoints.dart';
import '../models/gm_api_models.dart';
import '../models/operations_model.dart';
import '../models/task_model.dart';
import '../services/app_logger.dart';
import '../services/dio_client.dart';

abstract class IGmRepository {
  // 01. Auth & Profile
  Future<bool> changePassword({required String oldPassword, required String newPassword});

  // 02. Master Data & User Management
  Future<List<Map<String, dynamic>>> fetchTenants();
  Future<Map<String, dynamic>?> fetchTenantDetail(dynamic tenantId);
  Future<List<Map<String, dynamic>>> fetchMasterBranches();
  Future<Map<String, dynamic>?> createBranch({required String code, required String name, bool isActive = true});
  Future<Map<String, dynamic>?> updateBranch({required dynamic branchId, required Map<String, dynamic> data});
  Future<bool> deleteBranch(dynamic branchId);
  Future<List<Map<String, dynamic>>> fetchMasterDepartments();
  Future<Map<String, dynamic>?> createDepartment({
    required String name,
    required String group,
    required String checklistType,
    bool isActive = true,
  });
  Future<Map<String, dynamic>?> updateDepartment({required dynamic departmentId, required Map<String, dynamic> data});
  Future<bool> deleteDepartment(dynamic departmentId);
  Future<List<GmUserRecord>> fetchUsers({int? page});
  Future<GmUserRecord?> createUser(Map<String, dynamic> userData);
  Future<GmUserRecord?> fetchUserDetail(dynamic userId);
  Future<GmUserRecord?> updateUser(dynamic userId, Map<String, dynamic> userData);
  Future<bool> deleteUser(dynamic userId);
  Future<List<GmAssignableUser>> fetchAssignableUsers({
    dynamic branch,
    dynamic department,
    String? level,
  });

  // 03. Dashboard & Operations Monitoring
  Future<Map<String, dynamic>?> fetchDashboardSummary({dynamic branch, dynamic department, String? date});
  Future<Map<String, dynamic>?> fetchOperationsHub();
  Future<List<GmBranchInfo>> fetchBranches();
  Future<List<GmDepartmentInfo>> fetchDepartments();
  Future<List<GmDailyReportSubmissionItem>> fetchDailyReports({int? branch, String? status});
  Future<List<GmSectionDisplayItem>> fetchSectionArrangements({int? branch, String? status});
  Future<List<GmRegisterSubmissionItem>> fetchSectionRegisters({int? branch, dynamic registerType});

  // 04. GM Task Management & Lifecycle Flow
  Future<List<TaskItem>> fetchTasks({String? status, String? level, String? scope});
  Future<List<TaskItem>> fetchPendingTasksQueue();
  Future<TaskItem?> fetchTaskDetails(dynamic id);
  Future<Map<String, dynamic>> createTask(Map<String, dynamic> taskData);
  Future<TaskItem?> updateTask(dynamic taskId, Map<String, dynamic> patchData);
  Future<bool> acknowledgeTask({required dynamic taskId, required dynamic assignedTo});
  Future<TaskItem?> closeTask({required dynamic taskId, required String closureNote});
  Future<bool> submitTask({required dynamic taskId, required String details, List<String>? files});
  Future<bool> deleteTask(dynamic taskId);

  // 05. Checklists & SOP Templates
  Future<List<GmChecklistTemplate>> fetchChecklistTemplates();
  Future<GmChecklistTemplate?> createChecklistTemplate({required dynamic department, required String name, String status = 'draft'});
  Future<bool> publishChecklistTemplate(dynamic templateId);
  Future<List<GmTemplateQuestion>> fetchTemplateQuestions({dynamic templateId});
  Future<GmTemplateQuestion?> createTemplateQuestion(Map<String, dynamic> data);
  Future<GmTemplateQuestion?> updateTemplateQuestion(dynamic questionId, Map<String, dynamic> data);
  Future<List<Map<String, dynamic>>> fetchChecklists({String tab = 'pending', String? date});
  Future<Map<String, dynamic>?> createChecklistInstance(Map<String, dynamic> data);
  Future<Map<String, dynamic>?> fetchPublishedChecklistTemplate();
  Future<bool> submitChecklistInstance({required dynamic checklistId, required Map<String, dynamic> data});

  // 06. Section Arrangements & Registers
  Future<List<Map<String, dynamic>>> fetchSectionArrangementsList();
  Future<Map<String, dynamic>?> uploadSectionArrangement(Map<String, dynamic> data);
  Future<bool> uploadSectionArrangementImages(dynamic arrangementId, List<String> filePaths);
  Future<List<Map<String, dynamic>>> fetchRegisterTypes();
  Future<List<Map<String, dynamic>>> fetchRegisterSubmissions();
  Future<Map<String, dynamic>?> uploadRegisterSubmission(Map<String, dynamic> data);
  Future<bool> uploadRegisterAttachments(dynamic registerSubmissionId, List<String> filePaths);

  // 07. Arrears & Notifications
  Future<List<Map<String, dynamic>>> fetchArrearsItems();
  Future<bool> requestArrearsOverride({required dynamic arrearsId, required String reason});
  Future<List<Map<String, dynamic>>> fetchNotifications({String? category});
  Future<bool> markNotificationRead(dynamic notificationId);
  Future<bool> markAllNotificationsRead();

  // 08. Reports, Analytics & Exports
  Future<Map<String, dynamic>?> fetchComplianceMatrix();
  Future<List<Map<String, dynamic>>> fetchChecklistAnalytics();
  Future<Map<String, dynamic>?> generateChecklistAnalytics({required String date, required dynamic branch, dynamic department});
  Future<List<Map<String, dynamic>>> fetchSectionArrangementReports();
  Future<Map<String, dynamic>?> generateSectionArrangementReport({required String date, required dynamic branch});
  Future<List<Map<String, dynamic>>> fetchRegisterUpdateReports();
  Future<Map<String, dynamic>?> generateRegisterUpdateReport({required String date, required dynamic branch});
  Future<List<Map<String, dynamic>>> fetchTaskAnalyticsReports();
  Future<Map<String, dynamic>?> generateTaskAnalyticsReport({required String date, required dynamic branch, dynamic department});
  Future<List<Map<String, dynamic>>> fetchSopComplianceReports();
  Future<Map<String, dynamic>?> generateSopComplianceReport({required String dateFrom, required String dateTo, required dynamic branch});
  Future<dynamic> exportReport({required String type, required String format, String? dateFrom, String? dateTo, dynamic branch});
  Future<List<GmExportJob>> fetchExportJobs();
  Future<GmExportJob?> createExportJob(Map<String, dynamic> data);
  Future<List<GmExportSchedule>> fetchExportSchedules();
  Future<GmExportSchedule?> createExportSchedule(Map<String, dynamic> data);
  Future<bool> deleteExportSchedule(dynamic scheduleId);
}

/// Corporate GM Repository with Dio Client and graceful offline fallback
class GmRepository implements IGmRepository {
  final DioClient _client;

  GmRepository({DioClient? client}) : _client = client ?? DioClient.instance;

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

  bool _isSuccessStatus(int? statusCode) =>
      statusCode != null && statusCode >= 200 && statusCode < 300;

  // ---------------------------------------------------------------------------
  // 01. Auth & Profile
  // ---------------------------------------------------------------------------

  @override
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _client.post(
        APIEndPoints.changePassword,
        data: {'old_password': oldPassword, 'new_password': newPassword},
      );
      return _isSuccessStatus(response.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] changePassword error: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // 02. Master Data & User Management
  // ---------------------------------------------------------------------------

  @override
  Future<List<Map<String, dynamic>>> fetchTenants() async {
    try {
      final res = await _client.get(APIEndPoints.tenants);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchTenants error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> fetchTenantDetail(dynamic tenantId) async {
    try {
      final res = await _client.get(APIEndPoints.tenantDetail(tenantId));
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchTenantDetail error: $e');
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMasterBranches() async {
    try {
      final res = await _client.get(APIEndPoints.branches);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchMasterBranches error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> createBranch({
    required String code,
    required String name,
    bool isActive = true,
  }) async {
    try {
      final res = await _client.post(
        APIEndPoints.branches,
        data: {'code': code, 'name': name, 'is_active': isActive},
      );
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] createBranch error: $e');
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> updateBranch({
    required dynamic branchId,
    required Map<String, dynamic> data,
  }) async {
    try {
      final res = await _client.patch(APIEndPoints.branchDetail(branchId), data: data);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] updateBranch error: $e');
    }
    return null;
  }

  @override
  Future<bool> deleteBranch(dynamic branchId) async {
    try {
      final res = await _client.delete(APIEndPoints.branchDetail(branchId));
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] deleteBranch error: $e');
      return false;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMasterDepartments() async {
    try {
      final res = await _client.get(APIEndPoints.departments);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchMasterDepartments error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> createDepartment({
    required String name,
    required String group,
    required String checklistType,
    bool isActive = true,
  }) async {
    try {
      final res = await _client.post(
        APIEndPoints.departments,
        data: {
          'name': name,
          'group': group,
          'checklist_type': checklistType,
          'is_active': isActive,
        },
      );
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] createDepartment error: $e');
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> updateDepartment({
    required dynamic departmentId,
    required Map<String, dynamic> data,
  }) async {
    try {
      final res = await _client.patch(APIEndPoints.departmentDetail(departmentId), data: data);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] updateDepartment error: $e');
    }
    return null;
  }

  @override
  Future<bool> deleteDepartment(dynamic departmentId) async {
    try {
      final res = await _client.delete(APIEndPoints.departmentDetail(departmentId));
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] deleteDepartment error: $e');
      return false;
    }
  }

  @override
  Future<List<GmUserRecord>> fetchUsers({int? page}) async {
    try {
      final endpoint = page != null ? '${APIEndPoints.users}?page=$page' : APIEndPoints.users;
      final res = await _client.get(endpoint);
      if (_isSuccessStatus(res.statusCode)) {
        return _extractMapList(res.data).map(GmUserRecord.fromJson).toList();
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchUsers error: $e');
    }
    return [];
  }

  @override
  Future<GmUserRecord?> createUser(Map<String, dynamic> userData) async {
    try {
      final res = await _client.post(APIEndPoints.users, data: userData);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return GmUserRecord.fromJson(res.data as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] createUser error: $e');
    }
    return null;
  }

  @override
  Future<GmUserRecord?> fetchUserDetail(dynamic userId) async {
    try {
      final res = await _client.get(APIEndPoints.userDetail(userId));
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return GmUserRecord.fromJson(res.data as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchUserDetail error: $e');
    }
    return null;
  }

  @override
  Future<GmUserRecord?> updateUser(dynamic userId, Map<String, dynamic> userData) async {
    try {
      final res = await _client.patch(APIEndPoints.userDetail(userId), data: userData);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return GmUserRecord.fromJson(res.data as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] updateUser error: $e');
    }
    return null;
  }

  @override
  Future<bool> deleteUser(dynamic userId) async {
    try {
      final res = await _client.delete(APIEndPoints.userDetail(userId));
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] deleteUser error: $e');
      return false;
    }
  }

  @override
  Future<List<GmAssignableUser>> fetchAssignableUsers({
    dynamic branch,
    dynamic department,
    String? level,
  }) async {
    final endpoint = APIEndPoints.assignableUsers(
      branch: branch,
      department: department,
      level: level,
    );
    try {
      final res = await _client.get(endpoint);
      if (_isSuccessStatus(res.statusCode)) {
        final users = _extractMapList(res.data).map(GmAssignableUser.fromJson).toList();
        AppLogger.i('👥 [GM REPOSITORY] Loaded ${users.length} assignable users from $endpoint');
        return users;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchAssignableUsers error: $e');
    }
    return [];
  }

  // ---------------------------------------------------------------------------
  // 03. Dashboard & Operations Monitoring
  // ---------------------------------------------------------------------------

  @override
  Future<Map<String, dynamic>?> fetchDashboardSummary({
    dynamic branch,
    dynamic department,
    String? date,
  }) async {
    final endpoint = APIEndPoints.dashboardSummaryFiltered(
      branch: branch,
      department: department,
      date: date,
    );
    try {
      final response = await _client.get(endpoint);
      if (_isSuccessStatus(response.statusCode) &&
          response.data is Map<String, dynamic>) {
        AppLogger.i(
            '🏢 [GM REPOSITORY] Successfully fetched dashboard summary from $endpoint');
        return response.data as Map<String, dynamic>;
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Unexpected dashboard response: ${response.statusCode}',
      );
    } on DioException catch (e) {
      AppLogger.w(
          '⚠️ [GM REPOSITORY] Dashboard summary fetch failed (${e.message}).');
      rethrow;
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Unexpected error in summary: $e');
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>?> fetchOperationsHub() async {
    try {
      final res = await _client.get(APIEndPoints.operationsHub);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        AppLogger.i('🏢 [GM REPOSITORY] Loaded Operations Hub from ${APIEndPoints.operationsHub}');
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchOperationsHub error: $e');
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 04. GM Task Management & Lifecycle Flow
  // ---------------------------------------------------------------------------

  @override
  Future<List<TaskItem>> fetchTasks({
    String? status,
    String? level,
    String? scope,
  }) async {
    final endpoint = APIEndPoints.tasksFiltered(
      status: status,
      level: level,
      scope: scope,
    );
    try {
      final response = await _client.get(endpoint);
      if (_isSuccessStatus(response.statusCode)) {
        final rawList = _extractMapList(response.data, 'tasks');
        final tasks = <TaskItem>[];
        for (final item in rawList) {
          final task = _mapJsonToTaskItem(item, status);
          if (task != null) tasks.add(task);
        }
        AppLogger.i('🏢 [GM REPOSITORY] Loaded ${tasks.length} tasks from $endpoint');
        return tasks;
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Unexpected tasks response: ${response.statusCode}',
      );
    } on DioException catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Tasks fetch failed (${e.message}).');
      rethrow;
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Tasks fetch error: $e');
      rethrow;
    }
  }

  @override
  Future<List<TaskItem>> fetchPendingTasksQueue() async {
    try {
      final response = await _client.get(APIEndPoints.tasksPendingQueue);
      if (_isSuccessStatus(response.statusCode)) {
        final rawList = _extractMapList(response.data, 'tasks');
        final tasks = <TaskItem>[];
        for (final item in rawList) {
          final task = _mapJsonToTaskItem(item, 'pending');
          if (task != null) tasks.add(task);
        }
        AppLogger.i('🏢 [GM REPOSITORY] Loaded ${tasks.length} pending queue tasks');
        return tasks;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchPendingTasksQueue error: $e');
    }
    return [];
  }

  @override
  Future<TaskItem?> fetchTaskDetails(dynamic id) async {
    final cleanId = id.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    final endpoint = APIEndPoints.taskDetails(cleanId);
    try {
      final response = await _client.get(endpoint);
      if (_isSuccessStatus(response.statusCode)) {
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

      if (_isSuccessStatus(response.statusCode)) {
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
  Future<TaskItem?> updateTask(dynamic taskId, Map<String, dynamic> patchData) async {
    final cleanId = taskId.toString().replaceAll('api-task-', '').replaceAll('task-', '');
    try {
      final response = await _client.patch(APIEndPoints.updateTask(cleanId), data: patchData);
      if (_isSuccessStatus(response.statusCode) && response.data is Map<String, dynamic>) {
        AppLogger.i('✅ [GM REPOSITORY] Updated task #$cleanId');
        return _mapJsonToTaskItem(response.data as Map<String, dynamic>, null);
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] updateTask error for #$cleanId: $e');
    }
    return null;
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
      AppLogger.w('⚠️ [GM REPOSITORY] acknowledgeTask error for #$cleanId: $e');
      return false;
    }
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
      if (_isSuccessStatus(response.statusCode)) {
        AppLogger.i('✅ [GM REPOSITORY] Closed task #$cleanId by GM');
        if (response.data is Map<String, dynamic>) {
          return _mapJsonToTaskItem(response.data as Map<String, dynamic>, 'closed');
        }
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] closeTask error for #$cleanId: $e');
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
      return _isSuccessStatus(response.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] deleteTask error for #$cleanId: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // 05. Checklists & SOP Templates
  // ---------------------------------------------------------------------------

  @override
  Future<List<GmChecklistTemplate>> fetchChecklistTemplates() async {
    try {
      final res = await _client.get(APIEndPoints.checklistTemplates);
      if (_isSuccessStatus(res.statusCode)) {
        return _extractMapList(res.data).map(GmChecklistTemplate.fromJson).toList();
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchChecklistTemplates error: $e');
    }
    return [];
  }

  @override
  Future<GmChecklistTemplate?> createChecklistTemplate({
    required dynamic department,
    required String name,
    String status = 'draft',
  }) async {
    try {
      final res = await _client.post(
        APIEndPoints.checklistTemplates,
        data: {'department': department, 'name': name, 'status': status},
      );
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return GmChecklistTemplate.fromJson(res.data as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] createChecklistTemplate error: $e');
    }
    return null;
  }

  @override
  Future<bool> publishChecklistTemplate(dynamic templateId) async {
    try {
      final res = await _client.post(APIEndPoints.publishChecklistTemplate(templateId));
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] publishChecklistTemplate error: $e');
      return false;
    }
  }

  @override
  Future<List<GmTemplateQuestion>> fetchTemplateQuestions({dynamic templateId}) async {
    try {
      final res = await _client.get(APIEndPoints.templateQuestions(templateId: templateId));
      if (_isSuccessStatus(res.statusCode)) {
        return _extractMapList(res.data).map(GmTemplateQuestion.fromJson).toList();
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchTemplateQuestions error: $e');
    }
    return [];
  }

  @override
  Future<GmTemplateQuestion?> createTemplateQuestion(Map<String, dynamic> data) async {
    try {
      final res = await _client.post(APIEndPoints.templateQuestions(), data: data);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return GmTemplateQuestion.fromJson(res.data as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] createTemplateQuestion error: $e');
    }
    return null;
  }

  @override
  Future<GmTemplateQuestion?> updateTemplateQuestion(
    dynamic questionId,
    Map<String, dynamic> data,
  ) async {
    try {
      final res = await _client.patch(APIEndPoints.templateQuestionDetail(questionId), data: data);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return GmTemplateQuestion.fromJson(res.data as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] updateTemplateQuestion error: $e');
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchChecklists({
    String tab = 'pending',
    String? date,
  }) async {
    try {
      final res = await _client.get(APIEndPoints.checklistsByTab(tab, date: date));
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchChecklists error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> createChecklistInstance(Map<String, dynamic> data) async {
    try {
      final res = await _client.post(APIEndPoints.checklists, data: data);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] createChecklistInstance error: $e');
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> fetchPublishedChecklistTemplate() async {
    try {
      final res = await _client.get(APIEndPoints.checklistTemplate);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchPublishedChecklistTemplate error: $e');
    }
    return null;
  }

  @override
  Future<bool> submitChecklistInstance({
    required dynamic checklistId,
    required Map<String, dynamic> data,
  }) async {
    try {
      final res = await _client.post(APIEndPoints.submitChecklist(checklistId), data: data);
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] submitChecklistInstance error: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // 06. Section Arrangements & Registers
  // ---------------------------------------------------------------------------

  @override
  Future<List<Map<String, dynamic>>> fetchSectionArrangementsList() async {
    try {
      final res = await _client.get(APIEndPoints.sectionArrangements);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchSectionArrangementsList error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> uploadSectionArrangement(Map<String, dynamic> data) async {
    try {
      final formData = FormData.fromMap(data);
      final res = await _client.post(APIEndPoints.uploadSectionArrangement, data: formData);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] uploadSectionArrangement error: $e');
    }
    return null;
  }

  @override
  Future<bool> uploadSectionArrangementImages(
    dynamic arrangementId,
    List<String> filePaths,
  ) async {
    try {
      final multipartFiles = await Future.wait(
        filePaths.map((path) => MultipartFile.fromFile(path)),
      );
      final formData = FormData.fromMap({'images': multipartFiles});
      final res = await _client.post(
        APIEndPoints.uploadSectionArrangementImages(arrangementId),
        data: formData,
      );
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] uploadSectionArrangementImages error: $e');
      return false;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterTypes() async {
    try {
      final res = await _client.get(APIEndPoints.registerTypes);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchRegisterTypes error: $e');
    }
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterSubmissions() async {
    try {
      final res = await _client.get(APIEndPoints.registerSubmissions);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchRegisterSubmissions error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> uploadRegisterSubmission(Map<String, dynamic> data) async {
    try {
      final res = await _client.post(APIEndPoints.uploadRegister, data: data);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] uploadRegisterSubmission error: $e');
    }
    return null;
  }

  @override
  Future<bool> uploadRegisterAttachments(
    dynamic registerSubmissionId,
    List<String> filePaths,
  ) async {
    try {
      final multipartFiles = await Future.wait(
        filePaths.map((path) => MultipartFile.fromFile(path)),
      );
      final formData = FormData.fromMap({'images': multipartFiles});
      final res = await _client.post(
        APIEndPoints.uploadRegisterImages(registerSubmissionId),
        data: formData,
      );
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] uploadRegisterAttachments error: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // 07. Arrears & Notifications
  // ---------------------------------------------------------------------------

  @override
  Future<List<Map<String, dynamic>>> fetchArrearsItems() async {
    try {
      final res = await _client.get(APIEndPoints.arrears);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchArrearsItems error: $e');
    }
    return [];
  }

  @override
  Future<bool> requestArrearsOverride({
    required dynamic arrearsId,
    required String reason,
  }) async {
    try {
      final res = await _client.post(
        APIEndPoints.requestArrearsOverride(arrearsId),
        data: {'reason': reason},
      );
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] requestArrearsOverride error: $e');
      return false;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications({String? category}) async {
    try {
      final res = await _client.get(
        APIEndPoints.notificationsFiltered(category: category),
      );
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchNotifications error: $e');
    }
    return [];
  }

  @override
  Future<bool> markNotificationRead(dynamic notificationId) async {
    try {
      final res = await _client.post(APIEndPoints.markNotificationRead(notificationId));
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] markNotificationRead error: $e');
      return false;
    }
  }

  @override
  Future<bool> markAllNotificationsRead() async {
    try {
      final res = await _client.post(APIEndPoints.markAllNotificationsRead);
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] markAllNotificationsRead error: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // 08. Reports, Analytics & Exports
  // ---------------------------------------------------------------------------

  @override
  Future<Map<String, dynamic>?> fetchComplianceMatrix() async {
    try {
      final res = await _client.get(APIEndPoints.reportsComplianceMatrix);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchComplianceMatrix error: $e');
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchChecklistAnalytics() async {
    try {
      final res = await _client.get(APIEndPoints.reportsChecklistAnalytics);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchChecklistAnalytics error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> generateChecklistAnalytics({
    required String date,
    required dynamic branch,
    dynamic department,
  }) async {
    try {
      final res = await _client.post(
        APIEndPoints.generateChecklistAnalytics,
        data: {
          'date': date,
          'branch': branch,
          if (department != null) 'department': department,
        },
      );
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] generateChecklistAnalytics error: $e');
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchSectionArrangementReports() async {
    try {
      final res = await _client.get(APIEndPoints.reportsSectionArrangement);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchSectionArrangementReports error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> generateSectionArrangementReport({
    required String date,
    required dynamic branch,
  }) async {
    try {
      final res = await _client.post(
        APIEndPoints.generateSectionArrangementReport,
        data: {'date': date, 'branch': branch},
      );
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] generateSectionArrangementReport error: $e');
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRegisterUpdateReports() async {
    try {
      final res = await _client.get(APIEndPoints.reportsRegisterUpdates);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchRegisterUpdateReports error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> generateRegisterUpdateReport({
    required String date,
    required dynamic branch,
  }) async {
    try {
      final res = await _client.post(
        APIEndPoints.generateRegisterUpdatesReport,
        data: {'date': date, 'branch': branch},
      );
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] generateRegisterUpdateReport error: $e');
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchTaskAnalyticsReports() async {
    try {
      final res = await _client.get(APIEndPoints.reportsTaskAnalytics);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchTaskAnalyticsReports error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> generateTaskAnalyticsReport({
    required String date,
    required dynamic branch,
    dynamic department,
  }) async {
    try {
      final res = await _client.post(
        APIEndPoints.generateTaskAnalyticsReport,
        data: {
          'date': date,
          'branch': branch,
          if (department != null) 'department': department,
        },
      );
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] generateTaskAnalyticsReport error: $e');
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchSopComplianceReports() async {
    try {
      final res = await _client.get(APIEndPoints.reportsSopCompliance);
      if (_isSuccessStatus(res.statusCode)) return _extractMapList(res.data);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchSopComplianceReports error: $e');
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>?> generateSopComplianceReport({
    required String dateFrom,
    required String dateTo,
    required dynamic branch,
  }) async {
    try {
      final res = await _client.post(
        APIEndPoints.generateSopComplianceReport,
        data: {'date_from': dateFrom, 'date_to': dateTo, 'branch': branch},
      );
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return res.data as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] generateSopComplianceReport error: $e');
    }
    return null;
  }

  @override
  Future<dynamic> exportReport({
    required String type,
    required String format,
    String? dateFrom,
    String? dateTo,
    dynamic branch,
  }) async {
    try {
      final res = await _client.get(
        APIEndPoints.reportsExport(
          type: type,
          format: format,
          dateFrom: dateFrom,
          dateTo: dateTo,
          branch: branch,
        ),
      );
      if (_isSuccessStatus(res.statusCode)) return res.data;
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] exportReport error: $e');
    }
    return null;
  }

  @override
  Future<List<GmExportJob>> fetchExportJobs() async {
    try {
      final res = await _client.get(APIEndPoints.exportJobs);
      if (_isSuccessStatus(res.statusCode)) {
        return _extractMapList(res.data).map(GmExportJob.fromJson).toList();
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchExportJobs error: $e');
    }
    return [];
  }

  @override
  Future<GmExportJob?> createExportJob(Map<String, dynamic> data) async {
    try {
      final res = await _client.post(APIEndPoints.exportJobs, data: data);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return GmExportJob.fromJson(res.data as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] createExportJob error: $e');
    }
    return null;
  }

  @override
  Future<List<GmExportSchedule>> fetchExportSchedules() async {
    try {
      final res = await _client.get(APIEndPoints.exportSchedules);
      if (_isSuccessStatus(res.statusCode)) {
        return _extractMapList(res.data).map(GmExportSchedule.fromJson).toList();
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchExportSchedules error: $e');
    }
    return [];
  }

  @override
  Future<GmExportSchedule?> createExportSchedule(Map<String, dynamic> data) async {
    try {
      final res = await _client.post(APIEndPoints.exportSchedules, data: data);
      if (_isSuccessStatus(res.statusCode) && res.data is Map<String, dynamic>) {
        return GmExportSchedule.fromJson(res.data as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] createExportSchedule error: $e');
    }
    return null;
  }

  @override
  Future<bool> deleteExportSchedule(dynamic scheduleId) async {
    try {
      final res = await _client.delete(APIEndPoints.exportScheduleDetail(scheduleId));
      return _isSuccessStatus(res.statusCode);
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] deleteExportSchedule error: $e');
      return false;
    }
  }

  @override
  Future<List<GmBranchInfo>> fetchBranches() async {
    try {
      final response = await _client.get(APIEndPoints.monitoringBranchOverview);
      if (_isSuccessStatus(response.statusCode)) {
        final data = response.data;
        List rawList = [];
        if (data is Map<String, dynamic> && data['branches'] is List) {
          rawList = data['branches'] as List;
        } else if (data is Map<String, dynamic> && data['results'] is List) {
          rawList = data['results'] as List;
        } else if (data is List) {
          rawList = data;
        }
        final branches = rawList
            .whereType<Map<String, dynamic>>()
            .map(GmBranchInfo.fromApiJson)
            .toList();
        AppLogger.i(
            '🏢 [GM REPOSITORY] Loaded ${branches.length} branches from ${APIEndPoints.monitoringBranchOverview}');
        return branches;
      }
    } catch (e) {
      AppLogger.w(
          '⚠️ [GM REPOSITORY] ${APIEndPoints.monitoringBranchOverview} failed ($e), trying ${APIEndPoints.branches}');
    }

    try {
      final res = await _client.get(APIEndPoints.branches);
      if (_isSuccessStatus(res.statusCode)) {
        final branches =
            _extractMapList(res.data, 'branches').map(GmBranchInfo.fromApiJson).toList();
        AppLogger.i(
            '🏢 [GM REPOSITORY] Loaded ${branches.length} branches from ${APIEndPoints.branches}');
        return branches;
      }
      throw DioException(
        requestOptions: res.requestOptions,
        response: res,
        message: 'Unexpected branches response: ${res.statusCode}',
      );
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchBranches failed: $e');
      rethrow;
    }
  }

  @override
  Future<List<GmDepartmentInfo>> fetchDepartments() async {
    try {
      final response = await _client.get(APIEndPoints.monitoringDepartmentSop);
      if (_isSuccessStatus(response.statusCode)) {
        final data = response.data;
        List rawList = [];
        if (data is Map<String, dynamic> && data['departments'] is List) {
          rawList = data['departments'] as List;
        } else if (data is Map<String, dynamic> && data['results'] is List) {
          rawList = data['results'] as List;
        } else if (data is List) {
          rawList = data;
        }
        final depts = rawList
            .whereType<Map<String, dynamic>>()
            .map(GmDepartmentInfo.fromApiJson)
            .toList();
        AppLogger.i(
            '🏢 [GM REPOSITORY] Loaded ${depts.length} departments from ${APIEndPoints.monitoringDepartmentSop}');
        return depts;
      }
    } catch (e) {
      AppLogger.w(
          '⚠️ [GM REPOSITORY] ${APIEndPoints.monitoringDepartmentSop} failed ($e), trying ${APIEndPoints.departments}');
    }

    try {
      final res = await _client.get(APIEndPoints.departments);
      if (_isSuccessStatus(res.statusCode)) {
        final depts = _extractMapList(res.data, 'departments')
            .map(GmDepartmentInfo.fromApiJson)
            .toList();
        AppLogger.i(
            '🏢 [GM REPOSITORY] Loaded ${depts.length} departments from ${APIEndPoints.departments}');
        return depts;
      }
      throw DioException(
        requestOptions: res.requestOptions,
        response: res,
        message: 'Unexpected departments response: ${res.statusCode}',
      );
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchDepartments failed: $e');
      rethrow;
    }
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
      if (_isSuccessStatus(response.statusCode)) {
        final rawList = _extractMapList(response.data, 'reports');
        final reports =
            rawList.map(GmDailyReportSubmissionItem.fromApiJson).toList();
        AppLogger.i(
            '🏢 [GM REPOSITORY] Loaded ${reports.length} daily reports from $endpoint');
        return reports;
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Unexpected daily reports response: ${response.statusCode}',
      );
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchDailyReports failed: $e');
      rethrow;
    }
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
      if (_isSuccessStatus(response.statusCode)) {
        final rawList = _extractMapList(response.data, 'sections');
        final sections = rawList.map(GmSectionDisplayItem.fromApiJson).toList();
        AppLogger.i(
            '🏢 [GM REPOSITORY] Loaded ${sections.length} section arrangements from $endpoint');
        return sections;
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Unexpected section arrangements response: ${response.statusCode}',
      );
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchSectionArrangements failed: $e');
      rethrow;
    }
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
      if (_isSuccessStatus(response.statusCode)) {
        final rawList = _extractMapList(response.data, 'registers');
        final registers =
            rawList.map(GmRegisterSubmissionItem.fromApiJson).toList();
        AppLogger.i(
            '🏢 [GM REPOSITORY] Loaded ${registers.length} section registers from $endpoint');
        return registers;
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Unexpected section registers response: ${response.statusCode}',
      );
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] fetchSectionRegisters failed: $e');
      rethrow;
    }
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
    } catch (e) {
      AppLogger.w('⚠️ [GM REPOSITORY] Failed to parse task item: $e');
      return null;
    }
  }
}

