import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../theme/app_theme.dart';

/// Holds the 6 Common Filter Options for Task Management panels:
/// Branch, Department, Date, Task, Employee, Task Status (Pending / Completed / Overdue).
class TaskFilterCriteria {
  String branch;
  String department;
  DateTime? date;
  String taskQuery;
  String employee;
  String status; // 'All', 'Pending', 'Completed', 'Overdue'

  TaskFilterCriteria({
    this.branch = 'All',
    this.department = 'All',
    this.date,
    this.taskQuery = '',
    this.employee = 'All',
    this.status = 'All',
  });

  bool get hasActiveFilters =>
      branch != 'All' ||
      department != 'All' ||
      date != null ||
      taskQuery.trim().isNotEmpty ||
      employee != 'All' ||
      status != 'All';

  int get activeFilterCount {
    int count = 0;
    if (branch != 'All') count++;
    if (department != 'All') count++;
    if (date != null) count++;
    if (taskQuery.trim().isNotEmpty) count++;
    if (employee != 'All') count++;
    if (status != 'All') count++;
    return count;
  }

  void clear() {
    branch = 'All';
    department = 'All';
    date = null;
    taskQuery = '';
    employee = 'All';
    status = 'All';
  }

  List<TaskItem> apply(List<TaskItem> tasks) {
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
      if (date != null) {
        final target = t.targetExecutionDate.toLocal();
        final created = t.createdDate.toLocal();
        final submitted = t.submittedAt?.toLocal();
        final sameTarget = target.year == date!.year &&
            target.month == date!.month &&
            target.day == date!.day;
        final sameCreated = created.year == date!.year &&
            created.month == date!.month &&
            created.day == date!.day;
        final sameSubmitted = submitted != null &&
            submitted.year == date!.year &&
            submitted.month == date!.month &&
            submitted.day == date!.day;
        if (!sameTarget && !sameCreated && !sameSubmitted) {
          return false;
        }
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
                  label: criteria.date == null
                      ? 'Date'
                      : DateFormat('MMM d, y').format(criteria.date!),
                  isActive: criteria.date != null,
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
    if (criteria.date != null) {
      // Offer quick clear or pick new date
      final action = await showModalBottomSheet<String>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.calendar_today_rounded,
                    color: AppColors.primaryGreen),
                title: const Text('Change Date'),
                onTap: () => Navigator.pop(ctx, 'pick'),
              ),
              ListTile(
                leading: const Icon(Icons.clear_rounded, color: Colors.red),
                title: const Text('Clear Date Filter'),
                onTap: () => Navigator.pop(ctx, 'clear'),
              ),
            ],
          ),
        ),
      );
      if (action == 'clear') {
        criteria.date = null;
        onChanged();
        return;
      }
      if (action != 'pick' || !context.mounted) return;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: criteria.date ?? DateTime.now(),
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
    if (picked != null) {
      criteria.date = picked;
      onChanged();
    }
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
