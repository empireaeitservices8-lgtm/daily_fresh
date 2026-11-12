import 'package:flutter/material.dart';

/// SOP Blueprint: Modules 1–7 Daily Operations Reports
enum BlueprintReportType {
  inventoryOperations,
  warehousePackingOperations,
  salesSupervisors,
  crmReport,
  accountsReport,
  hrReports,
  storeManagerReport,
}

class BlueprintQuestion {
  final String id;
  final String question;
  final String category;
  final bool isRequired;

  const BlueprintQuestion({
    required this.id,
    required this.question,
    required this.category,
    this.isRequired = true,
  });
}

class BlueprintReportSchema {
  final BlueprintReportType type;
  final String title;
  final String moduleCode;
  final String department;
  final String description;
  final String cutOffDescription; // e.g., "Expires at 1:00 PM next day"
  final IconData icon;
  final Color accentColor;
  final List<BlueprintQuestion> questions;

  const BlueprintReportSchema({
    required this.type,
    required this.title,
    required this.moduleCode,
    required this.department,
    required this.description,
    this.cutOffDescription = 'Expires at 1:00 PM following day',
    required this.icon,
    required this.accentColor,
    required this.questions,
  });
}

class ReportBlueprintData {
  static const List<BlueprintReportSchema> allSchemas = [
    // Module 1: Daily Inventory Operations Report
    BlueprintReportSchema(
      type: BlueprintReportType.inventoryOperations,
      title: 'Daily Inventory Operations Report',
      moduleCode: 'Module 1',
      department: 'Inventory',
      description: 'Stock audit accuracy, aged stock segregation, and discrepancy reconciliations.',
      icon: Icons.inventory_2_rounded,
      accentColor: Color(0xFF0284C7),
      questions: [
        BlueprintQuestion(
          id: 'inv-1',
          question: 'Are physical cycle counts matched with ERP stock balances for primary aisles?',
          category: 'Cycle Count',
        ),
        BlueprintQuestion(
          id: 'inv-2',
          question: 'Is damaged or aged inventory properly recorded in the wastage register?',
          category: 'Wastage & Damage',
        ),
        BlueprintQuestion(
          id: 'inv-3',
          question: 'Were stock discrepancy logs submitted to the store auditor?',
          category: 'Audit & Compliance',
        ),
        BlueprintQuestion(
          id: 'inv-4',
          question: 'Are high-value inventory cages locked and key register signed?',
          category: 'Security',
        ),
      ],
    ),

    // Module 2: Daily Warehouse & Packing Operations Report
    BlueprintReportSchema(
      type: BlueprintReportType.warehousePackingOperations,
      title: 'Daily Warehouse & Packing Report',
      moduleCode: 'Module 2',
      department: 'Warehouse & Logistics',
      description: 'Inward receiving dock checks, repackaging, pallet safety, and staging.',
      icon: Icons.warehouse_rounded,
      accentColor: Color(0xFF0D9488),
      questions: [
        BlueprintQuestion(
          id: 'wh-1',
          question: 'Were all receiving docks inspected for safety and clear forklift lanes?',
          category: 'Dock Safety',
        ),
        BlueprintQuestion(
          id: 'wh-2',
          question: 'Are inwards PO shipments verified against delivery challans & GRN generated?',
          category: 'Inward Receiving',
        ),
        BlueprintQuestion(
          id: 'wh-3',
          question: 'Did packaging staff affix correct batch barcodes on repacked items?',
          category: 'Packing & Labeling',
        ),
        BlueprintQuestion(
          id: 'wh-4',
          question: 'Is temperature maintained in cold-room staging before floor transfer?',
          category: 'Cold Chain',
        ),
      ],
    ),

    // Module 3: Daily Sales Supervisors Report
    BlueprintReportSchema(
      type: BlueprintReportType.salesSupervisors,
      title: 'Daily Sales Supervisors Report',
      moduleCode: 'Module 3',
      department: 'Sales & Operations',
      description: 'Aisle facing, planogram compliance, price tag accuracy, and shift sales target.',
      icon: Icons.point_of_sale_rounded,
      accentColor: Color(0xFF16A34A),
      questions: [
        BlueprintQuestion(
          id: 'sl-1',
          question: 'Are all promotional end-caps fronted and faced according to planogram?',
          category: 'Merchandising',
        ),
        BlueprintQuestion(
          id: 'sl-2',
          question: 'Have all shelf edge price tags been verified with the POS system barcode scan?',
          category: 'Pricing',
        ),
        BlueprintQuestion(
          id: 'sl-3',
          question: 'Did floor supervisors perform the 10:00 AM FEFO stock rotation audit?',
          category: 'FEFO Compliance',
        ),
        BlueprintQuestion(
          id: 'sl-4',
          question: 'Were flash sale promotional items restocked from backroom?',
          category: 'Stock Refill',
        ),
      ],
    ),

    // Module 4: Daily CRM Report
    BlueprintReportSchema(
      type: BlueprintReportType.crmReport,
      title: 'Daily CRM Report',
      moduleCode: 'Module 4',
      department: 'Customer Relations (CRM)',
      description: 'Customer inquiries, loyalty club enrollments, feedback, and complaint resolutions.',
      icon: Icons.support_agent_rounded,
      accentColor: Color(0xFFD97706),
      questions: [
        BlueprintQuestion(
          id: 'crm-1',
          question: 'Were all customer complaint register tickets addressed within 2 hours?',
          category: 'Complaints',
        ),
        BlueprintQuestion(
          id: 'crm-2',
          question: 'Are loyalty membership sign-up targets achieved at front billing tills?',
          category: 'Loyalty Club',
        ),
        BlueprintQuestion(
          id: 'crm-3',
          question: 'Was customer assistance bell at customer service desk operational all day?',
          category: 'Service Quality',
        ),
        BlueprintQuestion(
          id: 'crm-4',
          question: 'Are customer return/refund slips reconciled with POS supervisor approvals?',
          category: 'Returns & Refunds',
        ),
      ],
    ),

    // Module 5: Daily Accounts Report
    BlueprintReportSchema(
      type: BlueprintReportType.accountsReport,
      title: 'Daily Accounts Report',
      moduleCode: 'Module 5',
      department: 'Finance & Accounts',
      description: 'Cash reconciliation, EDC credit card settlement, safe cash drop, and expense vouchers.',
      icon: Icons.account_balance_wallet_rounded,
      accentColor: Color(0xFF7C3AED),
      questions: [
        BlueprintQuestion(
          id: 'acc-1',
          question: 'Did all cashier tills balance with zero unverified cash short/excess?',
          category: 'Cash Balancing',
        ),
        BlueprintQuestion(
          id: 'acc-2',
          question: 'Are EDC card machine batch closure reports printed and attached?',
          category: 'Card Settlements',
        ),
        BlueprintQuestion(
          id: 'acc-3',
          question: 'Was end-of-day cash deposit safely secured in vault with dual signatures?',
          category: 'Safe Deposit',
        ),
        BlueprintQuestion(
          id: 'acc-4',
          question: 'Are petty cash receipts signed by the Store Manager?',
          category: 'Petty Cash',
        ),
      ],
    ),

    // Module 6: Daily HR Reports
    BlueprintReportSchema(
      type: BlueprintReportType.hrReports,
      title: 'Daily HR Report',
      moduleCode: 'Module 6',
      department: 'Human Resources',
      description: 'Staff biometric attendance, grooming standards, shift handovers, and training logs.',
      icon: Icons.badge_rounded,
      accentColor: Color(0xFFDC2626),
      questions: [
        BlueprintQuestion(
          id: 'hr-1',
          question: 'Is biometric attendance logged and shift roster fully staffed without shortage?',
          category: 'Attendance',
        ),
        BlueprintQuestion(
          id: 'hr-2',
          question: 'Did all floor staff adhere to uniform, hairnet, and ID badge grooming SOPs?',
          category: 'Grooming',
        ),
        BlueprintQuestion(
          id: 'hr-3',
          question: 'Was the 15-minute morning briefing conducted across all operational sections?',
          category: 'Briefing',
        ),
        BlueprintQuestion(
          id: 'hr-4',
          question: 'Are contractor / security agency attendance sheets signed and verified?',
          category: 'Contractor Logs',
        ),
      ],
    ),

    // Module 7: Daily Store Manager Report
    BlueprintReportSchema(
      type: BlueprintReportType.storeManagerReport,
      title: 'Daily Store Manager Report',
      moduleCode: 'Module 7',
      department: 'Store Management',
      description: 'Comprehensive store walk-through, revenue target vs actual, and safety compliance.',
      icon: Icons.storefront_rounded,
      accentColor: Color(0xFF0C5D37),
      questions: [
        BlueprintQuestion(
          id: 'sm-1',
          question: 'Was the mandatory 3-times-daily store floor walk-through completed?',
          category: 'Walk-Through',
        ),
        BlueprintQuestion(
          id: 'sm-2',
          question: 'Did overall daily revenue meet or exceed target threshold for the branch?',
          category: 'Sales Target',
        ),
        BlueprintQuestion(
          id: 'sm-3',
          question: 'Were fire exits, emergency lights, and fire extinguishers clear of obstruction?',
          category: 'Safety & EHS',
        ),
        BlueprintQuestion(
          id: 'sm-4',
          question: 'Are all daily section registers and arrangement photos verified?',
          category: 'Operations Review',
        ),
      ],
    ),
  ];

  /// Filter available blueprint reports based on staff department and role
  static List<BlueprintReportSchema> getReportsForUser({
    required String department,
    required bool isStoreManager,
    required bool isGeneralManager,
  }) {
    if (isStoreManager || isGeneralManager) {
      return allSchemas;
    }

    final deptLower = department.toLowerCase();

    return allSchemas.where((schema) {
      // Department matching
      if (deptLower.contains('inventory') || deptLower.contains('warehouse') || deptLower.contains('audit')) {
        return schema.type == BlueprintReportType.inventoryOperations ||
               schema.type == BlueprintReportType.warehousePackingOperations;
      }
      if (deptLower.contains('sales') || deptLower.contains('operations') || deptLower.contains('floor') || deptLower.contains('produce') || deptLower.contains('merchandising')) {
        return schema.type == BlueprintReportType.salesSupervisors;
      }
      if (deptLower.contains('crm') || deptLower.contains('customer') || deptLower.contains('service')) {
        return schema.type == BlueprintReportType.crmReport;
      }
      if (deptLower.contains('accounts') || deptLower.contains('finance') || deptLower.contains('cashier') || deptLower.contains('billing')) {
        return schema.type == BlueprintReportType.accountsReport;
      }
      if (deptLower.contains('hr') || deptLower.contains('human')) {
        return schema.type == BlueprintReportType.hrReports;
      }

      // Default fallback for Store Operations Supervisor: show Sales and Inventory
      return schema.type == BlueprintReportType.salesSupervisors ||
             schema.type == BlueprintReportType.inventoryOperations;
    }).toList();
  }

  /// Expiry rule: Daily reports expire at 1:00 PM on the following day
  static bool isReportExpired(DateTime reportDate, [DateTime? currentCheckTime]) {
    final now = currentCheckTime ?? DateTime.now();
    // Expiration is at 1:00 PM on the following day
    final followingDay1PM = DateTime(
      reportDate.year,
      reportDate.month,
      reportDate.day + 1,
      13, // 1:00 PM
      0,
    );
    return now.isAfter(followingDay1PM);
  }

  /// Section Arrangement daily cutoff: 10:00 AM on the same day
  static bool isSectionArrangementCutoffPassed(DateTime submissionDate, [DateTime? currentCheckTime]) {
    final now = currentCheckTime ?? DateTime.now();
    final today10AM = DateTime(
      submissionDate.year,
      submissionDate.month,
      submissionDate.day,
      10, // 10:00 AM
      0,
    );
    return now.isAfter(today10AM);
  }
}
