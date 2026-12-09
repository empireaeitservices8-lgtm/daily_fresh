/// DayFresh Store Operations & Management Portal
/// Centralized API Endpoints Configuration
class APIEndPoints {
  static const String baseUrl = "https://task001.pythonanywhere.com/api/v1";

  //auth
  static const String login = "/auth/login/";
  static const String me = "/auth/me/";
  static const String changePassword = "/auth/change-password/";
  static const String passwordReset = "/auth/password-reset/";

  //biometric authentication
  static String biometricStatus({String? deviceId}) {
    if (deviceId != null && deviceId.trim().isNotEmpty) {
      return "/auth/biometric/status/?device_id=${Uri.encodeQueryComponent(deviceId.trim())}";
    }
    return "/auth/biometric/status/";
  }
  static const String biometricRegister = "/auth/biometric/register/";
  static const String biometricLogin = "/auth/biometric/login/";
  static const String biometricDisable = "/auth/biometric/disable/";

  //master data & user management (GM Flow)
  static const String tenants = "/tenants/";
  static String tenantDetail(dynamic id) => "/tenants/$id/";
  static const String branches = "/branches/";
  static String branchDetail(dynamic id) => "/branches/$id/";
  static const String departments = "/departments/";
  static String departmentDetail(dynamic id) => "/departments/$id/";
  static const String users = "/users/";
  static String userDetail(dynamic id) => "/users/$id/";
  static String assignableUsers({dynamic branch, dynamic department, String? level}) {
    final List<String> params = [];
    if (branch != null && branch.toString().isNotEmpty && branch.toString() != 'all') {
      params.add('branch=$branch');
    }
    if (department != null && department.toString().isNotEmpty && department.toString() != 'all') {
      params.add('department=$department');
    }
    if (level != null && level.isNotEmpty && level != 'all' && level != 'All') {
      params.add('level=${level.toLowerCase().replaceAll('-', '_')}');
    }
    if (params.isEmpty) return "/users/assignable_users/";
    return "/users/assignable_users/?${params.join('&')}";
  }

  //dashboard & operations hub
  static const String dashboardSummary = "/dashboard/summary/";
  static String dashboardSummaryFiltered({dynamic branch, dynamic department, String? date}) {
    final List<String> params = [];
    if (branch != null && branch.toString().isNotEmpty) params.add('branch=$branch');
    if (department != null && department.toString().isNotEmpty) params.add('department=$department');
    if (date != null && date.isNotEmpty) params.add('date=$date');
    if (params.isEmpty) return dashboardSummary;
    return "$dashboardSummary?${params.join('&')}";
  }
  static const String operationsHub = "/operations/hub/";

  //notifications
  static const String notifications = "/notifications/";
  static String notificationsFiltered({String? category}) {
    if (category != null &&
        category.trim().isNotEmpty &&
        category.trim().toLowerCase() != 'all') {
      return "/notifications/?category=${Uri.encodeQueryComponent(category.trim().toLowerCase())}";
    }
    return notifications;
  }
  static String markNotificationRead(dynamic id) => "/notifications/$id/mark_read/";
  static const String markAllNotificationsRead = "/notifications/mark_all_read/";

  //tasks
  static const String tasks = "/tasks/";
  static const String tasksPendingQueue = "/tasks/pending/";
  static String tasksByStatus(String status) => "/tasks/?status=$status";
  static String tasksFiltered({String? status, String? level, String? scope}) {
    final List<String> params = [];
    if (status != null && status.isNotEmpty && status != 'all') {
      params.add('status=$status');
    }
    if (level != null && level.isNotEmpty && level != 'all' && level != 'All') {
      final cleanLevel = level.toLowerCase().replaceAll('-', '_');
      params.add('level=$cleanLevel');
    }
    if (scope != null && scope.isNotEmpty) {
      params.add('scope=$scope');
    }
    if (params.isEmpty) return tasks;
    return '$tasks?${params.join('&')}';
  }
  static const String pendingTasks = "/tasks/?status=pending";
  static const String inProgressTasks = "/tasks/?status=in_progress";
  static const String completedTasks = "/tasks/?status=completed";
  static const String overdueTasks = "/tasks/?status=overdue";
  static String taskDetails(dynamic id) => "/tasks/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '')}/";
  static String updateTask(dynamic id) => "/tasks/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '')}/";
  static String acknowledgeTask(dynamic id) => "/tasks/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '')}/acknowledge/";
  static String closeTask(dynamic id) => "/tasks/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '')}/close/";
  static String submitTask(dynamic id) => "/tasks/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '')}/submit/";
  static String staffTaskSubmission(dynamic id) =>
      "/staff/task-submission/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '').replaceAll('sub-', '')}/";
  static String deleteTask(dynamic id) => "/tasks/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '')}/";

  //checklists & SOP templates
  static const String checklistTemplates = "/checklist-templates/";
  static String publishChecklistTemplate(dynamic id) => "/checklist-templates/$id/publish/";
  static String templateQuestions({dynamic templateId}) {
    if (templateId != null && templateId.toString().isNotEmpty) {
      return "/template-questions/?template=$templateId";
    }
    return "/template-questions/";
  }
  static String templateQuestionDetail(dynamic id) => "/template-questions/$id/";
  static const String checklists = "/checklists/";
  static String checklistsByTab(String tab, {String? date}) {
    final datePart = date != null && date.isNotEmpty ? '&date=$date' : '';
    return "/checklists/?tab=$tab$datePart";
  }
  static const String staffChecklist = "/staff/checklist/";
  static const String checklistTemplate = "/checklists/template/";
  static const String pendingChecklists = "/checklists/?tab=pending";
  static const String completedChecklists = "/checklists/?tab=completed";
  static String checklistDetails(dynamic id) => "/checklists/$id/";
  static String submitChecklist(dynamic id) => "/checklists/$id/submit/";

  //section arrangements
  static const String sectionArrangements = "/section-arrangements/";
  static String sectionArrangementsFilter({int branch = 1, String? date}) =>
      "/section-arrangements/?branch=$branch${date != null && date.isNotEmpty ? '&date=$date' : ''}";
  static const String uploadSectionArrangement = "/sections/arrangement/";
  static String uploadSectionArrangementImages(dynamic id) =>
      "/section-arrangements/$id/upload_images/";

  //registers
  static const String registerTypes = "/register-types/";
  static const String registerSubmissions = "/register-submissions/";
  static const String uploadRegister = "/registers/upload/";
  static String uploadRegisterImages(dynamic id) =>
      "/register-submissions/$id/upload_images/";

  //arrears
  static const String arrears = "/arrears/";
  static String requestArrearsOverride(dynamic id) =>
      "/arrears/$id/request_override/";

  // Monitoring Screens API Collection (Postman)
  static const String monitoringDepartmentSop = "/monitoring/department-sop/";
  static String monitoringDailyOperations({int? branch, String? status}) {
    final List<String> params = [];
    if (branch != null) params.add('branch=$branch');
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
      params.add('status=${status.toLowerCase()}');
    }
    if (params.isEmpty) return "/monitoring/daily-operations/";
    return "/monitoring/daily-operations/?${params.join('&')}";
  }
  static String monitoringSectionArrangement({int? branch, String? status}) {
    final List<String> params = [];
    if (branch != null) params.add('branch=$branch');
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
      params.add('status=${status.toLowerCase()}');
    }
    if (params.isEmpty) return "/monitoring/section-arrangement/";
    return "/monitoring/section-arrangement/?${params.join('&')}";
  }
  static String monitoringSectionRegisters({int? branch, dynamic registerType}) {
    final List<String> params = [];
    if (branch != null) params.add('branch=$branch');
    if (registerType != null &&
        registerType.toString().isNotEmpty &&
        registerType.toString().toLowerCase() != 'all') {
      params.add('register_type=$registerType');
    }
    if (params.isEmpty) return "/monitoring/section-registers/";
    return "/monitoring/section-registers/?${params.join('&')}";
  }
  static const String monitoringBranchOverview = "/monitoring/branch-overview/";

  // Staff Personal Dashboard & Operations (Staff Postman Flow)
  static const String staffDashboard = "/staff/dashboard/";
  static const String staffDisplayUpdates = "/staff/display-updates/";
  static const String staffDailyOperations = "/staff/daily-operations/";
  static const String staffArrearsReport = "/staff/arrears-report/";

  // Store Manager / Department Manager (DM) Endpoints
  static const String storeManagerDashboard = "/store-manager/dashboard/";
  static const String storeManagerEodReports = "/store-manager/eod-reports/";
  static const String storeManagerAuditReview = "/store-manager/audit-review/";

  // 08. Reports, Analytics & Exports (GM Flow)
  static const String reportsComplianceMatrix = "/reports/compliancematrix/";
  static const String reportsChecklistAnalytics = "/reports/checklist-analytics/";
  static const String generateChecklistAnalytics = "/reports/checklist-analytics/generate/";
  static const String reportsSectionArrangement = "/reports/section-arrangement/";
  static const String generateSectionArrangementReport = "/reports/section-arrangement/generate/";
  static const String reportsRegisterUpdates = "/reports/register-updates/";
  static const String generateRegisterUpdatesReport = "/reports/register-updates/generate/";
  static const String reportsTaskAnalytics = "/reports/task-analytics/";
  static const String generateTaskAnalyticsReport = "/reports/task-analytics/generate/";
  static const String reportsSopCompliance = "/reports/sop-compliance/";
  static const String generateSopComplianceReport = "/reports/sop-compliance/generate/";
  static String reportsExport({
    required String type,
    required String format,
    String? dateFrom,
    String? dateTo,
    dynamic branch,
  }) {
    final params = ['type=$type', 'format=$format'];
    if (dateFrom != null && dateFrom.isNotEmpty) params.add('date_from=$dateFrom');
    if (dateTo != null && dateTo.isNotEmpty) params.add('date_to=$dateTo');
    if (branch != null && branch.toString().isNotEmpty && branch.toString() != 'all') {
      params.add('branch=$branch');
    }
    return "/reports/export/?${params.join('&')}";
  }
  static const String exportJobs = "/export-jobs/";
  static const String exportSchedules = "/export-schedules/";
  static String exportScheduleDetail(dynamic id) => "/export-schedules/$id/";
}

