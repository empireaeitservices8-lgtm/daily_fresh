/// DayFresh Store Operations & Management Portal
/// Centralized API Endpoints Configuration
class APIEndPoints {
  static const String baseUrl = "https://task001.pythonanywhere.com/api/v1";

  //auth
  static const String login = "/auth/login/";
  static const String me = "/auth/me/";
  static const String passwordReset = "/auth/password-reset/";

  //dashboard
  static const String dashboardSummary = "/dashboard/summary/";

  //notifications
  static const String notifications = "/notifications/";
  static String markNotificationRead(dynamic id) => "/notifications/$id/mark_read/";

  //tasks
  static const String tasks = "/tasks/";
  static String tasksByStatus(String status) => "/tasks/?status=$status";
  static String tasksFiltered({String? status, String? level}) {
    final List<String> params = [];
    if (status != null && status.isNotEmpty && status != 'all') {
      params.add('status=$status');
    }
    if (level != null && level.isNotEmpty && level != 'all' && level != 'All') {
      final cleanLevel = level.toLowerCase().replaceAll('-', '_');
      params.add('level=$cleanLevel');
    }
    if (params.isEmpty) return tasks;
    return '$tasks?${params.join('&')}';
  }
  static const String pendingTasks = "/tasks/?status=pending";
  static const String inProgressTasks = "/tasks/?status=inprogress";
  static const String completedTasks = "/tasks/?status=completed";
  static const String overdueTasks = "/tasks/?status=overdue";
  static String taskDetails(dynamic id) => "/tasks/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '')}/";
  static String submitTask(dynamic id) => "/tasks/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '')}/submit/";
  static String staffTaskSubmission(dynamic id) =>
      "/staff/task-submission/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '').replaceAll('sub-', '')}/";
  static String deleteTask(dynamic id) => "/tasks/${id.toString().replaceAll('api-task-', '').replaceAll('task-', '')}/";

  //checklists
  static const String checklists = "/checklists/";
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

  // Store Manager Endpoints
  static const String storeManagerEodReports = "/store-manager/eod-reports/";
  static const String storeManagerAuditReview = "/store-manager/audit-review/";
}

