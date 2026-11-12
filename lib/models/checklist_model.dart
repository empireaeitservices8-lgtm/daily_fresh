import 'package:flutter/material.dart';

enum ChecklistStatus {
  all,
  pending,
  completed,
  arears,
}

enum ChecklistAnswer {
  yes,
  no,
  na,
}

class ChecklistSubItem {
  final String id;
  final String title;
  bool isCompleted;
  ChecklistAnswer? answer;
  String? note;

  ChecklistSubItem({
    required this.id,
    required this.title,
    this.isCompleted = false,
    this.answer,
    this.note,
  });
}

class ChecklistItem {
  final String id;
  final String title;
  final String section;
  final String dueTime;
  final String? description;
  ChecklistStatus status;
  final String? notes;
  final List<ChecklistSubItem> subItems;
  DateTime? submittedAt;
  List<String> photos;
  final String? branch;
  final String? submitterName;
  DateTime? operationDate;
  DateTime? submissionDate;
  final String? challenges;
  List<String>? attachments;

  ChecklistItem({
    required this.id,
    required this.title,
    required this.section,
    required this.dueTime,
    this.description,
    required this.status,
    this.notes,
    List<ChecklistSubItem>? subItems,
    this.submittedAt,
    List<String>? photos,
    this.branch,
    this.submitterName,
    this.operationDate,
    this.submissionDate,
    this.challenges,
    this.attachments,
  })  : subItems = subItems ?? [],
        photos = photos ?? [];

  int get completedSubItemCount =>
      subItems.where((i) => i.isCompleted || i.answer == ChecklistAnswer.yes).length;

  int get totalSubItemCount => subItems.length;

  double get progress =>
      totalSubItemCount > 0 ? completedSubItemCount / totalSubItemCount : 0.0;

  Color get statusTextColor {
    switch (status) {
      case ChecklistStatus.completed:
        return const Color(0xFF16A34A);
      case ChecklistStatus.pending:
        return const Color(0xFFF97316);
      case ChecklistStatus.arears:
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF64748B);
    }
  }

  Color get statusBgColor {
    switch (status) {
      case ChecklistStatus.completed:
        return const Color(0xFFE8F8F0);
      case ChecklistStatus.pending:
        return const Color(0xFFFFF7ED);
      case ChecklistStatus.arears:
        return const Color(0xFFFEF2F2);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  String get statusLabel {
    switch (status) {
      case ChecklistStatus.completed:
        return 'Completed';
      case ChecklistStatus.pending:
        return 'Pending';
      case ChecklistStatus.arears:
        return 'Arears';
      default:
        return 'All';
    }
  }
}

/// Department EOD Report Templates according to Module B (Modules 1 - 7)
class DepartmentChecklistTemplates {
  static const List<String> departments = [
    'Store',
    'Inventory',
    'Warehouse & Packing',
    'Fresh Produce',
    'Dairy & Chilled Foods',
    'Bakery',
    'Sales & Operations',
    'CRM',
    'HR',
  ];

  static String getDefaultReportNameForDepartment(String department) {
    final dept = department.toLowerCase();
    if (dept.contains('invent')) return 'Daily Inventory Operations Report';
    if (dept.contains('ware') || dept.contains('pack')) return 'Daily Warehouse and Packing Operations Report';
    if (dept.contains('produce') || dept.contains('fresh')) return 'Daily Fresh Produce Quality Audit';
    if (dept.contains('dairy') || dept.contains('chill')) return 'Daily Chilled & Dairy Compliance Report';
    if (dept.contains('bakery')) return 'Daily Bakery & Food Safety Report';
    if (dept.contains('crm') || dept.contains('customer')) return 'Daily CRM Report';
    if (dept.contains('hr') || dept.contains('staff')) return 'Daily HR Reports';
    if (dept.contains('sales') || dept.contains('cashier')) return 'Daily Sales Supervisors Report';
    return 'Daily Store Manager Report';
  }

  static List<ChecklistSubItem> getSopCheckpointsForDepartment(String department) {
    final dept = department.toLowerCase();
    if (dept.contains('invent')) {
      return [
        ChecklistSubItem(id: 'inv-1', title: 'Inward goods receipt verified against purchase orders (PO)'),
        ChecklistSubItem(id: 'inv-2', title: 'Stock variances logged and reconciled with warehouse ledger'),
        ChecklistSubItem(id: 'inv-3', title: 'Pallet racking and aisle clearances inspected for safety'),
        ChecklistSubItem(id: 'inv-4', title: 'High-theft & sensitive SKU cycle count verified on floor'),
        ChecklistSubItem(id: 'inv-5', title: 'Return-to-Vendor (RTV) and damaged goods segregated'),
      ];
    } else if (dept.contains('ware') || dept.contains('pack')) {
      return [
        ChecklistSubItem(id: 'wp-1', title: 'Packing stations sanitized and dispatch materials stocked'),
        ChecklistSubItem(id: 'wp-2', title: 'Barcode scanners and weighing scales tested & operational'),
        ChecklistSubItem(id: 'wp-3', title: 'Inbound pallet staging area cleared and sorted'),
        ChecklistSubItem(id: 'wp-4', title: 'Outbound shipping manifests and vehicle dispatches reconciled'),
        ChecklistSubItem(id: 'wp-5', title: 'Hazardous materials and chemical storage secured'),
      ];
    } else if (dept.contains('produce') || dept.contains('fresh')) {
      return [
        ChecklistSubItem(id: 'prd-1', title: 'Fruit and vegetable misting systems active and calibrated'),
        ChecklistSubItem(id: 'prd-2', title: 'Substandard, bruised, and overripe items culled out'),
        ChecklistSubItem(id: 'prd-3', title: 'Produce display grading and shelf FEFO rotation verified'),
        ChecklistSubItem(id: 'prd-4', title: 'Digital price tags and weight scales calibrated and aligned'),
        ChecklistSubItem(id: 'prd-5', title: 'Cold storage chiller temperature recorded (Target: 2°C - 5°C)'),
      ];
    } else if (dept.contains('dairy') || dept.contains('chill')) {
      return [
        ChecklistSubItem(id: 'dry-1', title: 'Deep freezer and chiller unit temperatures recorded'),
        ChecklistSubItem(id: 'dry-2', title: 'Milk, yogurt, and cheese expiry dates checked (FEFO rule)'),
        ChecklistSubItem(id: 'dry-3', title: 'Condensation and defrost drainage systems clean'),
        ChecklistSubItem(id: 'dry-4', title: 'Defective or damaged packaging removed from customer reach'),
      ];
    } else if (dept.contains('bakery')) {
      return [
        ChecklistSubItem(id: 'bak-1', title: 'Baking ovens, proofer, and mixer equipment sanitized'),
        ChecklistSubItem(id: 'bak-2', title: 'Daily production batch records and ingredient logs filed'),
        ChecklistSubItem(id: 'bak-3', title: 'Fresh bread and pastry display cases enclosed and dust-free'),
        ChecklistSubItem(id: 'bak-4', title: 'Food contact surfaces sanitized per HACCP protocol'),
      ];
    } else if (dept.contains('crm') || dept.contains('customer')) {
      return [
        ChecklistSubItem(id: 'crm-1', title: 'Customer loyalty program new signups consolidated'),
        ChecklistSubItem(id: 'crm-2', title: 'Customer feedback and return complaints logged and resolved'),
        ChecklistSubItem(id: 'crm-3', title: 'Special customer delivery orders coordinated with dispatch'),
        ChecklistSubItem(id: 'crm-4', title: 'Loyalty card reader terminals operational at all cash desks'),
      ];
    } else if (dept.contains('hr') || dept.contains('staff')) {
      return [
        ChecklistSubItem(id: 'hr-1', title: 'Staff shift attendance and biometric check-ins audited'),
        ChecklistSubItem(id: 'hr-2', title: 'Uniform, badge, and grooming standards inspected'),
        ChecklistSubItem(id: 'hr-3', title: 'Overtime and shift handover roster confirmed'),
        ChecklistSubItem(id: 'hr-4', title: 'Safety incident and first-aid logs reviewed'),
      ];
    } else if (dept.contains('sales') || dept.contains('cashier')) {
      return [
        ChecklistSubItem(id: 'sal-1', title: 'POS billing thermal rolls and receipt printers checked'),
        ChecklistSubItem(id: 'sal-2', title: 'Queue management and express checkout counters assigned'),
        ChecklistSubItem(id: 'sal-3', title: 'Price tag accuracy and promotional signage verified'),
        ChecklistSubItem(id: 'sal-4', title: 'Shelf stock replenishment completed for high-velocity items'),
        ChecklistSubItem(id: 'sal-5', title: 'Customer return exchange log reviewed and closed'),
      ];
    } else {
      return [
        ChecklistSubItem(id: 'gen-1', title: 'Main store shutters and security perimeter inspected'),
        ChecklistSubItem(id: 'gen-2', title: 'All cash counters reconciliation & safe float verified'),
        ChecklistSubItem(id: 'gen-3', title: 'HVAC / Air conditioning and sales floor lighting operational'),
        ChecklistSubItem(id: 'gen-4', title: 'Floor walkways, fire exits, and customer aisles unobstructed'),
        ChecklistSubItem(id: 'gen-5', title: 'End-of-day staff attendance and shift handover completed'),
        ChecklistSubItem(id: 'gen-6', title: 'Waste bins cleared and compactor room secured'),
      ];
    }
  }
}
