/// Models for StoreAutoPilot - GM (General Manager) Full API Flow
library;

class GmAssignableUser {
  final int id;
  final String username;
  final String fullName;
  final String role;
  final int? branchId;
  final String? branchName;
  final int? departmentId;
  final String? departmentName;

  const GmAssignableUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    this.branchId,
    this.branchName,
    this.departmentId,
    this.departmentName,
  });

  String get displayLabel {
    final name = fullName.trim().isNotEmpty ? fullName.trim() : username;
    if (role.isEmpty) return name;
    return '$name ($role)';
  }

  factory GmAssignableUser.fromJson(Map<String, dynamic> json) {
    final first = json['first_name']?.toString() ?? '';
    final last = json['last_name']?.toString() ?? '';
    final combined = '$first $last'.trim();
    final name = json['full_name']?.toString().trim().isNotEmpty == true
        ? json['full_name'].toString().trim()
        : (json['name']?.toString().trim().isNotEmpty == true
            ? json['name'].toString().trim()
            : (combined.isNotEmpty
                ? combined
                : (json['username']?.toString() ?? 'Staff Member')));
    return GmAssignableUser(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      username: json['username']?.toString() ?? '',
      fullName: name,
      role: json['role_display']?.toString() ?? json['role']?.toString() ?? '',
      branchId: json['branch'] is int
          ? json['branch'] as int
          : int.tryParse(json['branch_id']?.toString() ?? json['branch']?.toString() ?? ''),
      branchName: json['branch_name']?.toString(),
      departmentId: json['department'] is int
          ? json['department'] as int
          : int.tryParse(json['department_id']?.toString() ?? json['department']?.toString() ?? ''),
      departmentName: json['department_name']?.toString(),
    );
  }
}

class GmUserRecord {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final int? branchId;
  final String? branchName;
  final int? departmentId;
  final String? departmentName;
  final String? phone;
  final String? visiblePassword;

  const GmUserRecord({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.branchId,
    this.branchName,
    this.departmentId,
    this.departmentName,
    this.phone,
    this.visiblePassword,
  });

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    return combined.isNotEmpty ? combined : username;
  }

  factory GmUserRecord.fromJson(Map<String, dynamic> json) {
    return GmUserRecord(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'staff',
      branchId: json['branch'] is int
          ? json['branch'] as int
          : int.tryParse(json['branch']?.toString() ?? ''),
      branchName: json['branch_name']?.toString(),
      departmentId: json['department'] is int
          ? json['department'] as int
          : int.tryParse(json['department']?.toString() ?? ''),
      departmentName: json['department_name']?.toString(),
      phone: json['phone']?.toString(),
      visiblePassword: json['visible_password']?.toString(),
    );
  }
}

class GmChecklistTemplate {
  final int id;
  final int? departmentId;
  final String departmentName;
  final String name;
  final String status;
  final int version;

  const GmChecklistTemplate({
    required this.id,
    this.departmentId,
    required this.departmentName,
    required this.name,
    required this.status,
    this.version = 1,
  });

  factory GmChecklistTemplate.fromJson(Map<String, dynamic> json) {
    return GmChecklistTemplate(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      departmentId: json['department'] is int
          ? json['department'] as int
          : int.tryParse(json['department']?.toString() ?? ''),
      departmentName: json['department_name']?.toString() ?? 'General',
      name: json['name']?.toString() ?? 'SOP Checklist',
      status: json['status']?.toString() ?? 'draft',
      version: json['version'] is int
          ? json['version'] as int
          : int.tryParse(json['version']?.toString() ?? '1') ?? 1,
    );
  }
}

class GmTemplateQuestion {
  final int id;
  final int templateId;
  final String text;
  final String answerType;
  final bool isCritical;
  final int order;

  const GmTemplateQuestion({
    required this.id,
    required this.templateId,
    required this.text,
    this.answerType = 'yes_no',
    this.isCritical = false,
    this.order = 1,
  });

  factory GmTemplateQuestion.fromJson(Map<String, dynamic> json) {
    return GmTemplateQuestion(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      templateId: json['template'] is int
          ? json['template'] as int
          : int.tryParse(json['template']?.toString() ?? '0') ?? 0,
      text: json['text']?.toString() ?? '',
      answerType: json['answer_type']?.toString() ?? 'yes_no',
      isCritical: json['is_critical'] == true,
      order: json['order'] is int
          ? json['order'] as int
          : int.tryParse(json['order']?.toString() ?? '1') ?? 1,
    );
  }
}

class GmExportJob {
  final int id;
  final String format;
  final String status;
  final List<String> reports;
  final String? fileUrl;
  final String? createdAt;

  const GmExportJob({
    required this.id,
    required this.format,
    required this.status,
    required this.reports,
    this.fileUrl,
    this.createdAt,
  });

  factory GmExportJob.fromJson(Map<String, dynamic> json) {
    return GmExportJob(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      format: json['format']?.toString() ?? 'xlsx',
      status: json['status']?.toString() ?? 'pending',
      reports: json['reports'] is List
          ? List<String>.from((json['reports'] as List).map((e) => e.toString()))
          : const [],
      fileUrl: json['file_url']?.toString() ?? json['file']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class GmExportSchedule {
  final int id;
  final String name;
  final String format;
  final String frequency;
  final bool isActive;
  final List<String> reports;
  final List<String> recipients;

  const GmExportSchedule({
    required this.id,
    required this.name,
    required this.format,
    required this.frequency,
    required this.isActive,
    required this.reports,
    required this.recipients,
  });

  factory GmExportSchedule.fromJson(Map<String, dynamic> json) {
    return GmExportSchedule(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? 'Executive Pack',
      format: json['format']?.toString() ?? 'pdf',
      frequency: json['frequency']?.toString() ?? 'weekly',
      isActive: json['is_active'] != false,
      reports: json['reports'] is List
          ? List<String>.from((json['reports'] as List).map((e) => e.toString()))
          : const [],
      recipients: json['recipients'] is List
          ? List<String>.from((json['recipients'] as List).map((e) => e.toString()))
          : const [],
    );
  }
}
