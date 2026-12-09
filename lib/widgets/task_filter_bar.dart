import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../theme/app_theme.dart';

enum DateFilterPeriod {
  allDates,
  today,
  last7Days,
  currentMonth,
  lastMonth,
  customRange,
}

/// Holds the 6 Common Filter Options for Task Management panels:
/// Branch, Department, Date, Task, Employee, Task Status (Pending / Completed / Overdue).
class TaskFilterCriteria {
  String branch;
  String department;
  DateTime? date;
  DateFilterPeriod datePeriod;
  DateTime? fromDate;
  DateTime? toDate;
  String taskQuery;
  String employee;
  String status; // 'All', 'Pending', 'Completed', 'Overdue'

  TaskFilterCriteria({
    this.branch = 'All',
    this.department = 'All',
    this.date,
    this.datePeriod = DateFilterPeriod.allDates,
    this.fromDate,
    this.toDate,
    this.taskQuery = '',
    this.employee = 'All',
    this.status = 'All',
  });

  bool get hasDateFilter =>
      date != null ||
      datePeriod != DateFilterPeriod.allDates ||
      fromDate != null ||
      toDate != null;

  bool get hasActiveFilters =>
      branch != 'All' ||
      department != 'All' ||
      hasDateFilter ||
      taskQuery.trim().isNotEmpty ||
      employee != 'All' ||
      status != 'All';

  int get activeFilterCount {
    int count = 0;
    if (branch != 'All') count++;
    if (department != 'All') count++;
    if (hasDateFilter) count++;
    if (taskQuery.trim().isNotEmpty) count++;
    if (employee != 'All') count++;
    if (status != 'All') count++;
    return count;
  }

  void clear() {
    branch = 'All';
    department = 'All';
    date = null;
    datePeriod = DateFilterPeriod.allDates;
    fromDate = null;
    toDate = null;
    taskQuery = '';
    employee = 'All';
    status = 'All';
  }

  String get datePillLabel {
    if (datePeriod != DateFilterPeriod.allDates) {
      switch (datePeriod) {
        case DateFilterPeriod.allDates:
          return 'Date';
        case DateFilterPeriod.today:
          return 'Today';
        case DateFilterPeriod.last7Days:
          return 'Last 7 Days';
        case DateFilterPeriod.currentMonth:
          return 'Current Month';
        case DateFilterPeriod.lastMonth:
          return 'Last Month';
        case DateFilterPeriod.customRange:
          if (fromDate != null && toDate != null) {
            return '${DateFormat('dd/MM').format(fromDate!)} - ${DateFormat('dd/MM').format(toDate!)}';
          }
          if (fromDate != null) {
            return 'From ${DateFormat('dd/MM/yy').format(fromDate!)}';
          }
          if (toDate != null) {
            return 'To ${DateFormat('dd/MM/yy').format(toDate!)}';
          }
          return 'Custom Range';
      }
    }
    if (fromDate != null || toDate != null) {
      if (fromDate != null && toDate != null) {
        return '${DateFormat('dd/MM').format(fromDate!)} - ${DateFormat('dd/MM').format(toDate!)}';
      }
      return fromDate != null
          ? 'From ${DateFormat('dd/MM/yy').format(fromDate!)}'
          : 'To ${DateFormat('dd/MM/yy').format(toDate!)}';
    }
    if (date != null) {
      return DateFormat('MMM d, y').format(date!);
    }
    return 'Date';
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _matchesDateBounds(TaskItem t, {DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    final today = _dayOnly(now);

    DateTime? start;
    DateTime? end;

    switch (datePeriod) {
      case DateFilterPeriod.allDates:
        if (date != null) {
          start = _dayOnly(date!);
          end = _dayOnly(date!);
        } else if (fromDate != null || toDate != null) {
          start = fromDate != null ? _dayOnly(fromDate!) : null;
          end = toDate != null ? _dayOnly(toDate!) : null;
        } else {
          return true;
        }
        break;
      case DateFilterPeriod.today:
        start = today;
        end = today;
        break;
      case DateFilterPeriod.last7Days:
        end = today;
        start = today.subtract(const Duration(days: 6));
        break;
      case DateFilterPeriod.currentMonth:
        start = DateTime(today.year, today.month, 1);
        end = DateTime(today.year, today.month + 1, 0);
        break;
      case DateFilterPeriod.lastMonth:
        final prevMonth = DateTime(today.year, today.month - 1, 1);
        start = prevMonth;
        end = DateTime(prevMonth.year, prevMonth.month + 1, 0);
        break;
      case DateFilterPeriod.customRange:
        start = fromDate != null ? _dayOnly(fromDate!) : null;
        end = toDate != null ? _dayOnly(toDate!) : null;
        if (start == null && end == null) return true;
        break;
    }

    bool inRange(DateTime candidate) {
      final d = _dayOnly(candidate.toLocal());
      if (start != null && d.isBefore(start)) return false;
      if (end != null && d.isAfter(end)) return false;
      return true;
    }

    if (inRange(t.targetExecutionDate)) return true;
    if (inRange(t.createdDate)) return true;
    if (t.submittedAt != null && inRange(t.submittedAt!)) return true;
    return false;
  }

  List<TaskItem> apply(List<TaskItem> tasks, {DateTime? nowOverride}) {
    final q = taskQuery.trim().toLowerCase();
    return tasks.where((t) {
      if (branch != 'All' &&
          !t.branch.toLowerCase().contains(branch.toLowerCase())) {
        return false;
      }
      if (department != 'All' &&
          !t.department.toLowerCase().contains(department.toLowerCase())) {
        return false;
      }
      if (!_matchesDateBounds(t, nowOverride: nowOverride)) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchTitle = t.title.toLowerCase().contains(q);
        final matchDesc = t.description.toLowerCase().contains(q);
        final matchCat = t.category.toLowerCase().contains(q);
        if (!matchTitle && !matchDesc && !matchCat) {
          return false;
        }
      }
      if (employee != 'All') {
        final empLower = employee.toLowerCase();
        final matchAssignee = t.assignedTo.toLowerCase().contains(empLower);
        final matchSubmitter = t.submitterName.toLowerCase().contains(empLower);
        if (!matchAssignee && !matchSubmitter) {
          return false;
        }
      }
      if (status != 'All') {
        switch (status) {
          case 'Pending':
            if (t.status != TaskStatus.pending &&
                t.status != TaskStatus.inProgress) {
              return false;
            }
            break;
          case 'Completed':
            if (t.status != TaskStatus.completed &&
                t.status != TaskStatus.submitted) {
              return false;
            }
            break;
          case 'Overdue':
            if (t.status != TaskStatus.overdue) {
              return false;
            }
            break;
        }
      }
      return true;
    }).toList();
  }
}

/// Reusable Common Filter Bar for Task Management Panels
class CommonTaskFilterBar extends StatelessWidget {
  final TaskFilterCriteria criteria;
  final TextEditingController taskSearchController;
  final List<String> branches;
  final List<String> departments;
  final List<String> employees;
  final bool showBranchFilter;
  final bool showDepartmentFilter;
  final bool showEmployeeFilter;
  final bool showStatusFilter;
  final VoidCallback onChanged;

  const CommonTaskFilterBar({
    super.key,
    required this.criteria,
    required this.taskSearchController,
    required this.branches,
    required this.departments,
    required this.employees,
    this.showBranchFilter = true,
    this.showDepartmentFilter = true,
    this.showEmployeeFilter = true,
    this.showStatusFilter = true,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Task Search Input + Filter Summary Button
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: TextField(
                    controller: taskSearchController,
                    onChanged: (val) {
                      criteria.taskQuery = val;
                      onChanged();
                    },
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppColors.textDark,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Filter by Task name...',
                      hintStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppColors.textLight,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textLight,
                        size: 18,
                      ),
                      suffixIcon: taskSearchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 16),
                              onPressed: () {
                                taskSearchController.clear();
                                criteria.taskQuery = '';
                                onChanged();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ),
              if (criteria.hasActiveFilters) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    taskSearchController.clear();
                    criteria.clear();
                    onChanged();
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.filter_alt_off_rounded,
                            size: 15, color: Color(0xFFDC2626)),
                        const SizedBox(width: 4),
                        Text(
                          'Reset (${criteria.activeFilterCount})',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),

          // Scrollable Filter Pills: Branch | Department | Date | Employee | Task Status
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (showStatusFilter)
                  _buildFilterPill(
                    context: context,
                    icon: Icons.flag_rounded,
                    label: criteria.status == 'All'
                        ? 'Status'
                        : 'Status: ${criteria.status}',
                    isActive: criteria.status != 'All',
                    onTap: () => _showOptionsModal(
                      context: context,
                      title: 'Filter by Task Status',
                      options: const ['All', 'Pending', 'Completed', 'Overdue'],
                      selectedValue: criteria.status,
                      onSelected: (val) {
                        criteria.status = val;
                        onChanged();
                      },
                    ),
                  ),
                if (showBranchFilter)
                  _buildFilterPill(
                    context: context,
                    icon: Icons.storefront_rounded,
                    label: criteria.branch == 'All' ? 'Branch' : criteria.branch,
                    isActive: criteria.branch != 'All',
                    onTap: () => _showOptionsModal(
                      context: context,
                      title: 'Filter by Branch',
                      options: ['All', ...branches],
                      selectedValue: criteria.branch,
                      onSelected: (val) {
                        criteria.branch = val;
                        onChanged();
                      },
                    ),
                  ),
                if (showDepartmentFilter)
                  _buildFilterPill(
                    context: context,
                    icon: Icons.category_rounded,
                    label: criteria.department == 'All'
                        ? 'Department'
                        : criteria.department,
                    isActive: criteria.department != 'All',
                    onTap: () => _showOptionsModal(
                      context: context,
                      title: 'Filter by Department',
                      options: ['All', ...departments],
                      selectedValue: criteria.department,
                      onSelected: (val) {
                        criteria.department = val;
                        onChanged();
                      },
                    ),
                  ),
                _buildFilterPill(
                  context: context,
                  icon: Icons.calendar_today_rounded,
                  label: criteria.datePillLabel,
                  isActive: criteria.hasDateFilter,
                  onTap: () => _pickDate(context),
                ),
                if (showEmployeeFilter)
                  _buildFilterPill(
                    context: context,
                    icon: Icons.person_outline_rounded,
                    label: criteria.employee == 'All'
                        ? 'Employee'
                        : criteria.employee,
                    isActive: criteria.employee != 'All',
                    onTap: () => _showOptionsModal(
                      context: context,
                      title: 'Filter by Employee',
                      options: ['All', ...employees],
                      selectedValue: criteria.employee,
                      onSelected: (val) {
                        criteria.employee = val;
                        onChanged();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFDCFCE7) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isActive ? AppColors.primaryGreen : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13.5,
                color: isActive ? AppColors.primaryGreen : AppColors.textMuted,
              ),
              const SizedBox(width: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                    color: isActive ? AppColors.primaryGreen : AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 15,
                color: isActive ? AppColors.primaryGreen : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    DateFilterPeriod selectedPeriod = criteria.date != null &&
            criteria.datePeriod == DateFilterPeriod.allDates
        ? DateFilterPeriod.customRange
        : criteria.datePeriod;
    DateTime? tempFrom = criteria.fromDate ?? criteria.date;
    DateTime? tempTo = criteria.toDate ?? criteria.date;

    const periodLabels = <(DateFilterPeriod, String)>[
      (DateFilterPeriod.allDates, 'All Dates'),
      (DateFilterPeriod.today, 'Today'),
      (DateFilterPeriod.last7Days, 'Last 7 Days'),
      (DateFilterPeriod.currentMonth, 'Current Month'),
      (DateFilterPeriod.lastMonth, 'Last Month'),
      (DateFilterPeriod.customRange, 'Custom Range'),
    ];

    Future<DateTime?> openSinglePicker(DateTime? initial) async {
      return await showDatePicker(
        context: context,
        initialDate: initial ?? DateTime.now(),
        firstDate: DateTime(2023),
        lastDate: DateTime(2028),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: AppColors.primaryGreen,
                onPrimary: Colors.white,
                onSurface: AppColors.textDark,
              ),
            ),
            child: child!,
          );
        },
      );
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.8,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Date Filter (Period)',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            criteria.date = null;
                            criteria.datePeriod = DateFilterPeriod.allDates;
                            criteria.fromDate = null;
                            criteria.toDate = null;
                            onChanged();
                            Navigator.pop(ctx);
                          },
                          child: Text(
                            'Reset',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ...periodLabels.map((entry) {
                              final period = entry.$1;
                              final label = entry.$2;
                              final isSelected = selectedPeriod == period;
                              return InkWell(
                                onTap: () {
                                  if (period == DateFilterPeriod.customRange) {
                                    setSheetState(() {
                                      selectedPeriod = period;
                                    });
                                  } else {
                                    criteria.date = null;
                                    criteria.datePeriod = period;
                                    criteria.fromDate = null;
                                    criteria.toDate = null;
                                    onChanged();
                                    Navigator.pop(ctx);
                                  }
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  margin: const EdgeInsets.only(bottom: 4),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFDCFCE7)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          label,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 14,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? AppColors.primaryGreen
                                                : AppColors.textDark,
                                          ),
                                        ),
                                      ),
                                      if (isSelected)
                                        const Icon(
                                          Icons.check_rounded,
                                          color: AppColors.primaryGreen,
                                          size: 20,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            if (selectedPeriod ==
                                DateFilterPeriod.customRange) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildDateRangeBox(
                                      label: 'FROM DATE',
                                      value: tempFrom,
                                      onTap: () async {
                                        final picked =
                                            await openSinglePicker(tempFrom);
                                        if (picked != null) {
                                          setSheetState(() {
                                            tempFrom = picked;
                                            if (tempTo != null &&
                                                tempTo!.isBefore(picked)) {
                                              tempTo = picked;
                                            }
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildDateRangeBox(
                                      label: 'TO DATE',
                                      value: tempTo,
                                      onTap: () async {
                                        final picked = await openSinglePicker(
                                            tempTo ?? tempFrom);
                                        if (picked != null) {
                                          setSheetState(() {
                                            tempTo = picked;
                                            if (tempFrom != null &&
                                                tempFrom!.isAfter(picked)) {
                                              tempFrom = picked;
                                            }
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                height: 46,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryGreen,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: () {
                                    criteria.date = null;
                                    criteria.datePeriod =
                                        DateFilterPeriod.customRange;
                                    criteria.fromDate = tempFrom;
                                    criteria.toDate = tempTo;
                                    onChanged();
                                    Navigator.pop(ctx);
                                  },
                                  child: Text(
                                    'Apply Date Range',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDateRangeBox({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    final text = value != null
        ? DateFormat('dd - MM - yyyy').format(value)
        : 'dd - mm - yyyy';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 5),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  text,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight:
                        value != null ? FontWeight.w600 : FontWeight.w500,
                    color:
                        value != null ? AppColors.textDark : AppColors.textLight,
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showOptionsModal({
    required BuildContext context,
    required String title,
    required List<String> options,
    required String selectedValue,
    required ValueChanged<String> onSelected,
  }) {
    final uniqueOptions = options.toSet().toList();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.65,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: uniqueOptions.length,
                  itemBuilder: (_, idx) {
                    final opt = uniqueOptions[idx];
                    final isSel = opt == selectedValue;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        opt,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                          color: isSel ? AppColors.primaryGreen : AppColors.textDark,
                        ),
                      ),
                      trailing: isSel
                          ? const Icon(Icons.check_rounded,
                              color: AppColors.primaryGreen, size: 20)
                          : null,
                      onTap: () {
                        onSelected(opt);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
