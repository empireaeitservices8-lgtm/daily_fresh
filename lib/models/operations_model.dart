import 'package:flutter/material.dart';

class GmBranchInfo {
  final String id;
  final int numericId;
  final String? branchCode;
  final String name;
  final String location;
  final String address;
  final String managerName;
  final int departmentCount;
  final int staffCount;
  final int pendingTasks;
  final int inProgressTasks;
  final int completedTasks;
  final int overdueTasks;
  final double complianceRate; // e.g. 0.96 (96%)
  final String performanceLevel; // 'Top Performance', 'Good', 'At-Risk'
  final List<String> departments;

  const GmBranchInfo({
    required this.id,
    this.numericId = 1,
    this.branchCode,
    required this.name,
    required this.location,
    required this.address,
    required this.managerName,
    required this.departmentCount,
    required this.staffCount,
    required this.pendingTasks,
    this.inProgressTasks = 2,
    required this.completedTasks,
    required this.overdueTasks,
    required this.complianceRate,
    required this.performanceLevel,
    required this.departments,
  });

  bool get isTopPerformance => complianceRate >= 0.95;
  bool get isAtRisk => complianceRate < 0.85;

  static const List<GmBranchInfo> defaultBranches = [
    GmBranchInfo(
      id: 'br-104',
      numericId: 1,
      branchCode: 'UT001',
      name: 'DayFresh Hypermarket #104 - City Center',
      location: 'City Center, Kochi',
      address: 'MG Road, Marine Drive, Kochi, Kerala 682011',
      managerName: 'Marcus Vance',
      departmentCount: 9,
      staffCount: 42,
      pendingTasks: 4,
      inProgressTasks: 3,
      completedTasks: 18,
      overdueTasks: 1,
      complianceRate: 0.94,
      performanceLevel: 'Good',
      departments: [
        'Inventory',
        'Store',
        'Sales and Operations',
        'Fresh Produce',
        'Dairy & Chilled Foods',
        'Meat & Butchery',
        'Fresh Bakery',
        'Dry Grocery & Beverages',
        'Customer Relations (CRM)',
      ],
    ),
    GmBranchInfo(
      id: 'br-105',
      numericId: 2,
      branchCode: 'KL002',
      name: 'DayFresh Supercenter - Edappally',
      location: 'Edappally, Kochi',
      address: 'Lulu Junction, Edappally, Kochi, Kerala 682024',
      managerName: 'Rashid Al-Mansoor',
      departmentCount: 9,
      staffCount: 38,
      pendingTasks: 3,
      inProgressTasks: 2,
      completedTasks: 21,
      overdueTasks: 0,
      complianceRate: 1.00,
      performanceLevel: 'Top Performance',
      departments: [
        'Inventory',
        'Store',
        'Sales and Operations',
        'Fresh Produce',
        'Dairy & Chilled Foods',
        'Meat & Butchery',
        'Fresh Bakery',
        'Dry Grocery & Beverages',
        'Customer Relations (CRM)',
      ],
    ),
    GmBranchInfo(
      id: 'br-106',
      name: 'DayFresh Flagship Store - Calicut',
      location: 'Mavoor Road, Calicut',
      address: 'Focus Mall Complex, Mavoor Rd, Kozhikode, Kerala 673004',
      managerName: 'Nandita Menon',
      departmentCount: 9,
      staffCount: 35,
      pendingTasks: 5,
      inProgressTasks: 4,
      completedTasks: 16,
      overdueTasks: 2,
      complianceRate: 0.82,
      performanceLevel: 'At-Risk',
      departments: [
        'Fresh Produce',
        'Dairy & Chilled Foods',
        'Meat & Butchery',
        'Fresh Bakery',
        'Dry Grocery & Beverages',
        'Household & Personal Care',
        'Inventory & Warehouse',
        'Sales and Operations',
        'Customer Relations (CRM)',
      ],
    ),
    GmBranchInfo(
      id: 'br-107',
      name: 'DayFresh Express - Trivandrum South',
      location: 'Pattom, Trivandrum',
      address: 'Near Secretariat, Pattom, Thiruvananthapuram, Kerala 695004',
      managerName: 'Sanjay Pillai',
      departmentCount: 7,
      staffCount: 27,
      pendingTasks: 2,
      inProgressTasks: 1,
      completedTasks: 15,
      overdueTasks: 0,
      complianceRate: 0.96,
      performanceLevel: 'Top Performance',
      departments: [
        'Fresh Produce',
        'Dairy & Chilled Foods',
        'Meat & Butchery',
        'Fresh Bakery',
        'Dry Grocery & Beverages',
        'Household & Personal Care',
        'Sales and Operations',
      ],
    ),
  ];

  factory GmBranchInfo.fromApiJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final int numericId = rawId is int ? rawId : (int.tryParse(rawId?.toString() ?? '0') ?? 0);
    final String branchCode = json['code']?.toString() ?? '';
    final String name = json['name']?.toString() ?? 'Branch #$numericId';
    final String location = json['location']?.toString() ??
        json['address']?.toString() ??
        (branchCode.isNotEmpty ? branchCode : name);
    final String manager = json['store_manager']?.toString() ??
        json['manager_name']?.toString() ??
        'Unassigned';

    List<String> deptNames = [];
    int deptCount = 0;
    if (json['departments'] is int) {
      deptCount = json['departments'] as int;
    } else if (json['departments'] is List) {
      final rawDepts = json['departments'] as List;
      deptCount = rawDepts.length;
      deptNames = rawDepts
          .map((e) => e is Map ? (e['name']?.toString() ?? '') : e.toString())
          .where((s) => s.trim().isNotEmpty)
          .toList();
    } else if (json['department_count'] is int) {
      deptCount = json['department_count'] as int;
    }

    final int staff = json['staff_members'] is int
        ? json['staff_members'] as int
        : (json['staff_count'] is int ? json['staff_count'] as int : 0);

    double compliance = 0.0;
    if (json['compliance_percentage'] is num) {
      compliance = (json['compliance_percentage'] as num) / 100.0;
    } else if (json['compliance_rate'] is num) {
      compliance = (json['compliance_rate'] as num) > 1.0
          ? (json['compliance_rate'] as num) / 100.0
          : (json['compliance_rate'] as num).toDouble();
    }

    final String status = json['status']?.toString() ??
        (compliance >= 0.95
            ? 'TOP PERFORMANCE'
            : (compliance > 0 && compliance < 0.85 ? 'AT-RISK' : 'ACTIVE'));

    final tasksSummary = json['tasks_summary'] is Map<String, dynamic>
        ? json['tasks_summary'] as Map<String, dynamic>
        : <String, dynamic>{};

    final int pending = tasksSummary['pending'] is int ? tasksSummary['pending'] as int : 0;
    final int inProg = tasksSummary['in_progress'] is int ? tasksSummary['in_progress'] as int : 0;
    final int completed = tasksSummary['completed'] is int ? tasksSummary['completed'] as int : 0;
    final int overdue = tasksSummary['overdue'] is int ? tasksSummary['overdue'] as int : 0;

    return GmBranchInfo(
      id: 'br-$numericId',
      numericId: numericId,
      branchCode: branchCode.isNotEmpty ? branchCode : null,
      name: name,
      location: location,
      address: json['address']?.toString() ?? location,
      managerName: manager,
      departmentCount: deptCount,
      staffCount: staff,
      pendingTasks: pending,
      inProgressTasks: inProg,
      completedTasks: completed,
      overdueTasks: overdue,
      complianceRate: compliance,
      performanceLevel: status,
      departments: deptNames,
    );
  }
}

class GmDepartmentInfo {
  final String id;
  final String name;
  final String managerName;
  final String managerPhone;
  final String branch;
  final int assignedTasks;
  final int pendingTasks;
  final int inProgressTasks;
  final int completedTasks;
  final int overdueTasks;
  final String checklistStatus; // 'Completed', 'Pending', 'In Arrears'
  final String sectionArrangementStatus; // 'On-Time (Before 10:00 AM)', 'Delayed (Arrears)', 'Pending'
  final String sectionRegisterStatus; // 'Submitted (9/9)', 'Partial', 'Pending'
  final double performanceScore; // e.g. 0.94 (94%)
  final IconData icon;
  final Color accentColor;

  const GmDepartmentInfo({
    required this.id,
    required this.name,
    required this.managerName,
    required this.managerPhone,
    this.branch = 'DayFresh Hypermarket #104 - City Center',
    required this.assignedTasks,
    required this.pendingTasks,
    this.inProgressTasks = 1,
    required this.completedTasks,
    required this.overdueTasks,
    required this.checklistStatus,
    required this.sectionArrangementStatus,
    required this.sectionRegisterStatus,
    required this.performanceScore,
    required this.icon,
    required this.accentColor,
  });

  bool get isTopPerformance => performanceScore >= 0.95;
  bool get isAtRisk => performanceScore < 0.85;

  static const List<GmDepartmentInfo> defaultDepartments = [
    GmDepartmentInfo(
      id: 'dept-1',
      name: 'Fresh Produce',
      managerName: 'Maria Santos',
      managerPhone: '+91 98451 11001',
      assignedTasks: 6,
      pendingTasks: 1,
      inProgressTasks: 1,
      completedTasks: 4,
      overdueTasks: 0,
      checklistStatus: 'Completed',
      sectionArrangementStatus: 'On-Time (09:30 AM)',
      sectionRegisterStatus: 'Submitted (Wastage & FEFO)',
      performanceScore: 0.96,
      icon: Icons.eco_rounded,
      accentColor: Color(0xFF16A34A),
    ),
    GmDepartmentInfo(
      id: 'dept-2',
      name: 'Dairy & Chilled Foods',
      managerName: 'Ahmed Khan',
      managerPhone: '+91 98451 11002',
      assignedTasks: 5,
      pendingTasks: 1,
      inProgressTasks: 1,
      completedTasks: 3,
      overdueTasks: 0,
      checklistStatus: 'Completed',
      sectionArrangementStatus: 'On-Time (09:50 AM)',
      sectionRegisterStatus: 'Submitted (FEFO & Temp)',
      performanceScore: 0.88,
      icon: Icons.egg_alt_rounded,
      accentColor: Color(0xFF0284C7),
    ),
    GmDepartmentInfo(
      id: 'dept-3',
      name: 'Meat & Butchery',
      managerName: 'Elena Rostova',
      managerPhone: '+91 98451 11003',
      assignedTasks: 4,
      pendingTasks: 0,
      inProgressTasks: 1,
      completedTasks: 3,
      overdueTasks: 0,
      checklistStatus: 'Completed',
      sectionArrangementStatus: 'On-Time (09:15 AM)',
      sectionRegisterStatus: 'Submitted (Cold Chain & Outward)',
      performanceScore: 0.97,
      icon: Icons.restaurant_rounded,
      accentColor: Color(0xFFDC2626),
    ),
    GmDepartmentInfo(
      id: 'dept-4',
      name: 'Fresh Bakery',
      managerName: 'Priya Sharma',
      managerPhone: '+91 98451 11004',
      assignedTasks: 5,
      pendingTasks: 1,
      inProgressTasks: 1,
      completedTasks: 3,
      overdueTasks: 1,
      checklistStatus: 'Arrears (Cutoff 01:00 PM)',
      sectionArrangementStatus: 'Delayed (10:30 AM - Arrears)',
      sectionRegisterStatus: 'Submitted (Production)',
      performanceScore: 0.91,
      icon: Icons.bakery_dining_rounded,
      accentColor: Color(0xFFD97706),
    ),
    GmDepartmentInfo(
      id: 'dept-5',
      name: 'Dry Grocery & Beverages',
      managerName: 'David Chen',
      managerPhone: '+91 98451 11005',
      assignedTasks: 8,
      pendingTasks: 2,
      inProgressTasks: 2,
      completedTasks: 4,
      overdueTasks: 2,
      checklistStatus: 'Pending Review',
      sectionArrangementStatus: 'Delayed (11:00 AM - Arrears)',
      sectionRegisterStatus: 'Submitted (Wastage & Stock-Out)',
      performanceScore: 0.82, // <85% At-risk
      icon: Icons.local_grocery_store_rounded,
      accentColor: Color(0xFF7C3AED),
    ),
    GmDepartmentInfo(
      id: 'dept-6',
      name: 'Household & Personal Care',
      managerName: 'Kavita Menon',
      managerPhone: '+91 98451 11006',
      assignedTasks: 4,
      pendingTasks: 0,
      inProgressTasks: 1,
      completedTasks: 3,
      overdueTasks: 0,
      checklistStatus: 'Completed',
      sectionArrangementStatus: 'On-Time (09:40 AM)',
      sectionRegisterStatus: 'Submitted (Registers Log)',
      performanceScore: 0.96,
      icon: Icons.cleaning_services_rounded,
      accentColor: Color(0xFF0D9488),
    ),
    GmDepartmentInfo(
      id: 'dept-7',
      name: 'Inventory & Warehouse',
      managerName: 'Suresh Kumar',
      managerPhone: '+91 98451 11007',
      assignedTasks: 7,
      pendingTasks: 1,
      inProgressTasks: 2,
      completedTasks: 4,
      overdueTasks: 0,
      checklistStatus: 'Completed',
      sectionArrangementStatus: 'On-Time (Dock Staging)',
      sectionRegisterStatus: 'Submitted (Inward & Disposal)',
      performanceScore: 0.94,
      icon: Icons.warehouse_rounded,
      accentColor: Color(0xFF2563EB),
    ),
    GmDepartmentInfo(
      id: 'dept-8',
      name: 'Sales and Operations',
      managerName: 'Priya Nair',
      managerPhone: '+91 98451 11008',
      assignedTasks: 6,
      pendingTasks: 1,
      inProgressTasks: 1,
      completedTasks: 4,
      overdueTasks: 0,
      checklistStatus: 'Completed',
      sectionArrangementStatus: 'On-Time (09:55 AM)',
      sectionRegisterStatus: 'Submitted (Section Monitoring)',
      performanceScore: 0.92,
      icon: Icons.point_of_sale_rounded,
      accentColor: Color(0xFF059669),
    ),
    GmDepartmentInfo(
      id: 'dept-9',
      name: 'Customer Relations (CRM)',
      managerName: 'Rahul Roy',
      managerPhone: '+91 98451 11009',
      assignedTasks: 4,
      pendingTasks: 0,
      inProgressTasks: 1,
      completedTasks: 3,
      overdueTasks: 0,
      checklistStatus: 'Completed',
      sectionArrangementStatus: 'On-Time (Front Desk)',
      sectionRegisterStatus: 'Submitted (Complaint Register)',
      performanceScore: 0.95,
      icon: Icons.support_agent_rounded,
      accentColor: Color(0xFFEA580C),
    ),
  ];

  factory GmDepartmentInfo.fromApiJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final int numericId = rawId is int ? rawId : (int.tryParse(rawId?.toString() ?? '0') ?? 0);
    final String name = json['name']?.toString() ?? 'Department #$numericId';

    final String managerRaw = json['department_manager']?.toString() ??
        json['manager_name']?.toString() ??
        'Unassigned';
    String mgrName = managerRaw;
    String mgrPhone = json['manager_phone']?.toString() ?? json['phone']?.toString() ?? '';
    if (managerRaw.contains('(') && managerRaw.contains(')')) {
      final parts = managerRaw.split('(');
      mgrName = parts[0].trim();
      mgrPhone = parts[1].replaceAll(')', '').trim();
    }

    final String checklistStatus = json['checklist_submission']?.toString() ?? 'Pending';
    final String sectionArrangement = json['section_arrangement']?.toString() ?? 'Pending';
    final String sectionRegisters = json['section_registers']?.toString() ?? 'Pending';

    double perf = 0.0;
    if (json['performance_percentage'] is num) {
      perf = (json['performance_percentage'] as num) / 100.0;
    } else if (json['performance_score'] is num) {
      perf = (json['performance_score'] as num) > 1.0
          ? (json['performance_score'] as num) / 100.0
          : (json['performance_score'] as num).toDouble();
    }

    final tasksSummary = json['tasks_summary'] is Map<String, dynamic>
        ? json['tasks_summary'] as Map<String, dynamic>
        : <String, dynamic>{};

    final int assigned = tasksSummary['assigned'] is int ? tasksSummary['assigned'] as int : 0;
    final int pending = tasksSummary['pending'] is int ? tasksSummary['pending'] as int : 0;
    final int completed = tasksSummary['completed'] is int ? tasksSummary['completed'] as int : 0;
    final int overdue = tasksSummary['overdue'] is int ? tasksSummary['overdue'] as int : 0;

    IconData icon = Icons.category_rounded;
    Color color = const Color(0xFF16A34A);
    final lowerName = name.toLowerCase();
    if (lowerName.contains('produce') || lowerName.contains('fruit')) {
      icon = Icons.eco_rounded;
      color = const Color(0xFF16A34A);
    } else if (lowerName.contains('dairy') || lowerName.contains('chill')) {
      icon = Icons.egg_alt_rounded;
      color = const Color(0xFF0284C7);
    } else if (lowerName.contains('meat') || lowerName.contains('butcher')) {
      icon = Icons.restaurant_rounded;
      color = const Color(0xFFDC2626);
    } else if (lowerName.contains('bakery')) {
      icon = Icons.bakery_dining_rounded;
      color = const Color(0xFFD97706);
    } else if (lowerName.contains('grocery') || lowerName.contains('beverage')) {
      icon = Icons.local_grocery_store_rounded;
      color = const Color(0xFF7C3AED);
    } else if (lowerName.contains('household') || lowerName.contains('care')) {
      icon = Icons.cleaning_services_rounded;
      color = const Color(0xFF0D9488);
    } else if (lowerName.contains('inventory') || lowerName.contains('warehouse')) {
      icon = Icons.warehouse_rounded;
      color = const Color(0xFF2563EB);
    } else if (lowerName.contains('sales') || lowerName.contains('operations')) {
      icon = Icons.point_of_sale_rounded;
      color = const Color(0xFF059669);
    } else if (lowerName.contains('customer') || lowerName.contains('crm')) {
      icon = Icons.support_agent_rounded;
      color = const Color(0xFFEA580C);
    }

    return GmDepartmentInfo(
      id: 'dept-$numericId',
      name: name,
      managerName: mgrName,
      managerPhone: mgrPhone,
      branch: json['branch_name']?.toString() ?? json['branch']?.toString() ?? '',
      assignedTasks: assigned > 0 ? assigned : (pending + completed + overdue),
      pendingTasks: pending,
      completedTasks: completed,
      overdueTasks: overdue,
      checklistStatus: checklistStatus,
      sectionArrangementStatus: sectionArrangement,
      sectionRegisterStatus: sectionRegisters,
      performanceScore: perf,
      icon: icon,
      accentColor: color,
    );
  }
}

class GmDailyReportSubmissionItem {
  final String id;
  final String reportTitle;
  final String moduleCode;
  final String branch;
  final String department;
  final String submitter;
  final DateTime submissionDate;
  final String status;
  final bool isArrears;
  final List<Map<String, String>> answers;
  final List<String> attachedFiles;
  final int answersCount;
  final String action;

  const GmDailyReportSubmissionItem({
    required this.id,
    required this.reportTitle,
    required this.moduleCode,
    required this.branch,
    required this.department,
    required this.submitter,
    required this.submissionDate,
    required this.status,
    this.isArrears = false,
    required this.answers,
    this.attachedFiles = const [],
    this.answersCount = 0,
    this.action = 'Inspect Responses',
  });

  factory GmDailyReportSubmissionItem.fromApiJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final idStr = 'rep-$rawId';
    final title = json['report_title']?.toString() ?? 'Daily Operations Report';
    final module = json['module']?.toString() ?? '';
    final entity = json['entity']?.toString() ?? json['branch_name']?.toString() ?? '';
    final submitter = json['submitter']?.toString() ?? json['submitter_name']?.toString() ?? 'Unknown';
    final subStatus = json['submission_status']?.toString() ?? json['status']?.toString() ?? '';
    final answersCount = json['answers_count'] is int ? json['answers_count'] as int : 0;
    final action = json['action']?.toString() ?? 'Inspect Responses';
    final parsedDate = DateTime.tryParse(
          json['submitted_at']?.toString() ?? json['created_at']?.toString() ?? '',
        )?.toLocal() ??
        DateTime.now();

    final rawAnswers = json['answers'];
    final parsedAnswers = <Map<String, String>>[];
    if (rawAnswers is List) {
      for (final a in rawAnswers) {
        if (a is Map) {
          parsedAnswers.add({
            'q': a['question']?.toString() ?? a['q']?.toString() ?? '',
            'a': a['answer']?.toString() ?? a['a']?.toString() ?? '',
          });
        }
      }
    }

    final rawFiles = json['attached_files'] ?? json['files'];
    final parsedFiles = rawFiles is List
        ? rawFiles.map((f) => f.toString()).where((s) => s.isNotEmpty).toList()
        : <String>[];

    final bool isArr = subStatus.toLowerCase().contains('arrear') || subStatus.toLowerCase().contains('late');

    return GmDailyReportSubmissionItem(
      id: idStr,
      reportTitle: title,
      moduleCode: module.isNotEmpty ? 'Module $module' : 'Report',
      branch: entity,
      department: json['department_name']?.toString() ??
          (entity.contains('-') ? entity.split('-').last.trim() : ''),
      submitter: submitter,
      submissionDate: parsedDate,
      status: subStatus,
      isArrears: isArr,
      answersCount: answersCount > 0 ? answersCount : parsedAnswers.length,
      action: action,
      answers: parsedAnswers,
      attachedFiles: parsedFiles,
    );
  }
}

class GmSectionDisplayItem {
  final String id;
  final String branch;
  final String department;
  final String sectionName;
  final DateTime submissionDate;
  final String submitterName;
  final List<String> photoUrls;
  final String status;
  final bool isArrears;
  final String notes;
  final int photosCount;

  const GmSectionDisplayItem({
    required this.id,
    required this.branch,
    required this.department,
    required this.sectionName,
    required this.submissionDate,
    required this.submitterName,
    required this.photoUrls,
    required this.status,
    this.isArrears = false,
    required this.notes,
    this.photosCount = 0,
  });

  factory GmSectionDisplayItem.fromApiJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final idStr = 'disp-$rawId';
    final dept = json['department']?.toString() ?? json['department_name']?.toString() ?? '';
    final task = json['task']?.toString() ?? json['section_name']?.toString() ?? 'Section Arrangement ($dept)';
    final location = json['location']?.toString() ?? json['branch_name']?.toString() ?? '';
    final lead = json['lead']?.toString() ?? json['submitter_name']?.toString() ?? '';
    final status = json['status']?.toString() ?? '';
    final desc = json['description']?.toString() ?? json['notes']?.toString() ?? '';
    final parsedDate = DateTime.tryParse(
          json['submitted_at']?.toString() ?? json['created_at']?.toString() ?? '',
        )?.toLocal() ??
        DateTime.now();

    final rawPhotos = json['photos'] ?? json['images'] ?? json['photo_urls'];
    final parsedPhotos = <String>[];
    if (rawPhotos is List) {
      for (final p in rawPhotos) {
        if (p is Map) {
          final url = p['image']?.toString() ?? p['url']?.toString() ?? '';
          if (url.isNotEmpty) parsedPhotos.add(url);
        } else if (p.toString().isNotEmpty) {
          parsedPhotos.add(p.toString());
        }
      }
    }
    final photosCount = json['photos_count'] is int ? json['photos_count'] as int : parsedPhotos.length;

    final bool isArr = status.toLowerCase().contains('arrear') ||
        status.toLowerCase().contains('delayed') ||
        status.toLowerCase().contains('late');

    return GmSectionDisplayItem(
      id: idStr,
      branch: location,
      department: dept,
      sectionName: task,
      submissionDate: parsedDate,
      submitterName: lead,
      photoUrls: parsedPhotos,
      status: status,
      isArrears: isArr,
      notes: desc,
      photosCount: photosCount,
    );
  }
}

class GmRegisterSubmissionItem {
  final String id;
  final String branch;
  final String department;
  final String registerTypeId;
  final String registerTypeName;
  final DateTime submissionDate;
  final String submitterName;
  final String notes;
  final List<String> fileNames;
  final String status;
  final int documentsCount;
  final String action;

  const GmRegisterSubmissionItem({
    required this.id,
    required this.branch,
    required this.department,
    required this.registerTypeId,
    required this.registerTypeName,
    required this.submissionDate,
    required this.submitterName,
    required this.notes,
    required this.fileNames,
    this.status = 'Verified',
    this.documentsCount = 0,
    this.action = 'Inspect',
  });

  factory GmRegisterSubmissionItem.fromApiJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final idStr = 'reg-$rawId';
    final regName = json['register_name']?.toString() ?? json['register_type_name']?.toString() ?? 'Register Entry';
    final status = json['status']?.toString() ?? '';
    final location = json['location']?.toString() ?? json['branch_name']?.toString() ?? '';
    final loggedBy = json['logged_by']?.toString() ?? json['submitter_name']?.toString() ?? '';
    final desc = json['description']?.toString() ?? json['notes']?.toString() ?? '';
    final parsedDate = DateTime.tryParse(
          json['created_at']?.toString() ?? json['submitted_at']?.toString() ?? '',
        )?.toLocal() ??
        DateTime.now();

    final rawFiles = json['files'] ?? json['attachments'] ?? json['documents'];
    final parsedFiles = <String>[];
    if (rawFiles is List) {
      for (final f in rawFiles) {
        if (f is Map) {
          final name = f['file']?.toString() ?? f['name']?.toString() ?? f['url']?.toString() ?? '';
          if (name.isNotEmpty) parsedFiles.add(name);
        } else if (f.toString().isNotEmpty) {
          parsedFiles.add(f.toString());
        }
      }
    }
    final docsCount = json['documents_count'] is int ? json['documents_count'] as int : parsedFiles.length;
    final action = json['action']?.toString() ?? 'Inspect';

    String branch = location;
    String dept = json['department_name']?.toString() ?? '';
    if (location.contains(',')) {
      final parts = location.split(',');
      branch = parts[0].trim();
      if (dept.isEmpty) dept = parts[1].trim();
    }

    return GmRegisterSubmissionItem(
      id: idStr,
      branch: branch,
      department: dept,
      registerTypeId: regName.toLowerCase().replaceAll(' ', '_'),
      registerTypeName: regName,
      submissionDate: parsedDate,
      submitterName: loggedBy,
      notes: desc,
      fileNames: parsedFiles,
      status: status,
      documentsCount: docsCount,
      action: action,
    );
  }
}

