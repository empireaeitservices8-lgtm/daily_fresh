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
    final int numericId = rawId is int ? rawId : (int.tryParse(rawId?.toString() ?? '1') ?? 1);
    final String branchCode = json['code']?.toString() ?? 'DF-$numericId';
    final String name = json['name']?.toString() ?? 'Branch #$numericId';
    final String location = json['location']?.toString() ?? name;
    final String manager = json['store_manager']?.toString() ?? json['manager_name']?.toString() ?? 'Store Manager';

    int deptCount = 9;
    if (json['departments'] is int) {
      deptCount = json['departments'] as int;
    } else if (json['departments'] is List) {
      deptCount = (json['departments'] as List).length;
    }

    final int staff = json['staff_members'] is int
        ? json['staff_members'] as int
        : (json['staff_count'] is int ? json['staff_count'] as int : 35);

    double compliance = 0.94;
    if (json['compliance_percentage'] is num) {
      compliance = (json['compliance_percentage'] as num) / 100.0;
    } else if (json['compliance_rate'] is num) {
      compliance = (json['compliance_rate'] as num) > 1.0
          ? (json['compliance_rate'] as num) / 100.0
          : (json['compliance_rate'] as num).toDouble();
    }

    final String status = json['status']?.toString() ??
        (compliance >= 0.95
            ? '100% TOP PERFORMANCE'
            : (compliance < 0.85 ? '84% AT-RISK' : '94% COMPLIANT'));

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
      branchCode: branchCode,
      name: name,
      location: location,
      address: location,
      managerName: manager,
      departmentCount: deptCount,
      staffCount: staff,
      pendingTasks: pending,
      inProgressTasks: inProg,
      completedTasks: completed,
      overdueTasks: overdue,
      complianceRate: compliance,
      performanceLevel: status,
      departments: const [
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
    final int numericId = rawId is int ? rawId : (int.tryParse(rawId?.toString() ?? '1') ?? 1);
    final String name = json['name']?.toString() ?? 'Department #$numericId';

    final String managerRaw = json['department_manager']?.toString() ?? 'Department Manager';
    String mgrName = managerRaw;
    String mgrPhone = '+91 98451 11000';
    if (managerRaw.contains('(') && managerRaw.contains(')')) {
      final parts = managerRaw.split('(');
      mgrName = parts[0].trim();
      mgrPhone = parts[1].replaceAll(')', '').trim();
    }

    final String checklistStatus = json['checklist_submission']?.toString() ?? 'Completed';
    final String sectionArrangement = json['section_arrangement']?.toString() ?? 'On-Time (09:30 AM)';
    final String sectionRegisters = json['section_registers']?.toString() ?? 'Submitted (2 Registers)';

    double perf = 1.0;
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
    final module = json['module']?.toString() ?? '1-7';
    final entity = json['entity']?.toString() ?? 'DF-MAIN - DayFresh Main Store';
    final submitter = json['submitter']?.toString() ?? 'Department Manager';
    final subStatus = json['submission_status']?.toString() ?? 'ON-TIME SUBMISSION';
    final answersCount = json['answers_count'] is int ? json['answers_count'] as int : 12;
    final action = json['action']?.toString() ?? 'Inspect Responses';

    final bool isArr = subStatus.toLowerCase().contains('arrear') || subStatus.toLowerCase().contains('late');

    return GmDailyReportSubmissionItem(
      id: idStr,
      reportTitle: title,
      moduleCode: 'Module $module',
      branch: entity,
      department: entity.contains('-') ? entity.split('-').last.trim() : 'Operations',
      submitter: submitter,
      submissionDate: DateTime.now(),
      status: subStatus,
      isArrears: isArr,
      answersCount: answersCount,
      action: action,
      answers: [
        {'q': 'Daily operational checklist checkpoints verified?', 'a': 'All section items verified and confirmed.'},
        {'q': 'Staff attendance and roster coverage confirmed?', 'a': 'On-duty roster active.'},
      ],
      attachedFiles: ['Operations_Report_$rawId.pdf'],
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
    final dept = json['department']?.toString() ?? 'Section';
    final task = json['task']?.toString() ?? 'Section Arrangement ($dept)';
    final location = json['location']?.toString() ?? 'DayFresh Main Store';
    final lead = json['lead']?.toString() ?? 'Department Lead';
    final status = json['status']?.toString() ?? 'SUBMITTED ON-TIME';
    final desc = json['description']?.toString() ?? 'Morning section arrangement completed.';
    final photosCount = json['photos_count'] is int ? json['photos_count'] as int : 2;

    final bool isArr = status.toLowerCase().contains('arrear') ||
        status.toLowerCase().contains('delayed') ||
        status.toLowerCase().contains('late');

    return GmSectionDisplayItem(
      id: idStr,
      branch: location,
      department: dept,
      sectionName: task,
      submissionDate: DateTime.now(),
      submitterName: lead,
      photoUrls: [
        'https://images.unsplash.com/photo-1542838132-92c53300491e?w=500&auto=format&fit=crop&q=60',
        'https://images.unsplash.com/photo-1578916171728-46686eac8d58?w=500&auto=format&fit=crop&q=60',
      ],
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
    this.documentsCount = 1,
    this.action = 'Inspect',
  });

  factory GmRegisterSubmissionItem.fromApiJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final idStr = 'reg-$rawId';
    final regName = json['register_name']?.toString() ?? 'Register Entry';
    final status = json['status']?.toString() ?? 'VERIFIED';
    final location = json['location']?.toString() ?? 'DayFresh Main Store';
    final loggedBy = json['logged_by']?.toString() ?? 'Store Ops';
    final desc = json['description']?.toString() ?? 'Register entry logged.';
    final docsCount = json['documents_count'] is int ? json['documents_count'] as int : 1;
    final action = json['action']?.toString() ?? 'Inspect';

    String branch = location;
    String dept = 'Store Ops';
    if (location.contains(',')) {
      final parts = location.split(',');
      branch = parts[0].trim();
      dept = parts[1].trim();
    }

    return GmRegisterSubmissionItem(
      id: idStr,
      branch: branch,
      department: dept,
      registerTypeId: regName.toLowerCase().replaceAll(' ', '_'),
      registerTypeName: regName,
      submissionDate: DateTime.now(),
      submitterName: loggedBy,
      notes: desc,
      fileNames: ['Register_Document_$rawId.pdf'],
      status: status,
      documentsCount: docsCount,
      action: action,
    );
  }
}

