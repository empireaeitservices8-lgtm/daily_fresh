import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../staff/submitted_tasks_screen.dart';

class StaffMemberMonitorItem {
  final String id;
  final String name;
  final String role;
  final String department;
  final String employeeId;
  final String shift;
  final int assignedTasks;
  final int completedTasks;
  final int pendingTasks;
  final String checklistStatus;
  final double complianceRate;
  final Color deptColor;

  const StaffMemberMonitorItem({
    required this.id,
    required this.name,
    required this.role,
    required this.department,
    required this.employeeId,
    required this.shift,
    required this.assignedTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.checklistStatus,
    required this.complianceRate,
    required this.deptColor,
  });
}

class StaffMonitoringScreen extends StatefulWidget {
  final AppState state;

  const StaffMonitoringScreen({super.key, required this.state});

  @override
  State<StaffMonitoringScreen> createState() => _StaffMonitoringScreenState();
}

class _StaffMonitoringScreenState extends State<StaffMonitoringScreen> {
  String _selectedDeptFilter = 'All';

  List<StaffMemberMonitorItem> _buildStaffList() {
    final user = widget.state.currentUser;
    final pendingCount = widget.state.pendingTasksCount;
    final completedCount = widget.state.completedTasksCount;
    final totalCount = widget.state.totalTasksCount;
    final compliance = widget.state.progressPercentage / 100.0;

    final List<StaffMemberMonitorItem> list = [
      StaffMemberMonitorItem(
        id: 'staff-${user.id ?? 1}',
        name: user.name,
        role: user.role,
        department: user.department,
        employeeId: user.employeeId,
        shift: '08:00 AM - 05:00 PM',
        assignedTasks: totalCount > 0 ? totalCount : 1,
        completedTasks: completedCount,
        pendingTasks: pendingCount,
        checklistStatus: completedCount > 0 ? 'Completed' : 'Active',
        complianceRate: compliance > 0 ? compliance : 0.95,
        deptColor: const Color(0xFF16A34A),
      ),
    ];

    final seen = <String>{user.name.toLowerCase()};
    for (final task in widget.state.allTasks) {
      final assignee = task.assignedTo.trim();
      if (assignee.isNotEmpty && !seen.contains(assignee.toLowerCase())) {
        seen.add(assignee.toLowerCase());
        list.add(
          StaffMemberMonitorItem(
            id: 'assignee-${task.id}',
            name: assignee,
            role: '${task.department} Specialist',
            department: task.department,
            employeeId: 'DF-STF-${task.id}',
            shift: '08:00 AM - 04:30 PM',
            assignedTasks: 1,
            completedTasks:
                task.status == TaskStatus.completed || task.status == TaskStatus.submitted ? 1 : 0,
            pendingTasks: task.status == TaskStatus.pending ? 1 : 0,
            checklistStatus: 'Active',
            complianceRate: 0.92,
            deptColor: const Color(0xFF0284C7),
          ),
        );
      }
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final branchName = widget.state.currentUser.storeBranch;
    final staffMembers = _buildStaffList();

    final departments = [
      'All',
      ...staffMembers.map((s) => s.department).toSet(),
    ];

    final filteredStaff = _selectedDeptFilter == 'All'
        ? staffMembers
        : staffMembers.where((s) => s.department == _selectedDeptFilter).toList();

    final totalTasks = staffMembers.fold<int>(0, (sum, s) => sum + s.assignedTasks);
    final completedTasks = staffMembers.fold<int>(0, (sum, s) => sum + s.completedTasks);
    final pendingTasks = staffMembers.fold<int>(0, (sum, s) => sum + s.pendingTasks);

    return Scaffold(
      backgroundColor: GmColors.background,
      appBar: AppBar(
        backgroundColor: GmColors.primaryNavy,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Staff & Department Monitoring',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Branch Scope Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [GmColors.primaryNavy, GmColors.secondaryBlue],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: GmColors.elevatedShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.storefront_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          branchName,
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildSummaryItem('Staff on Shift', '${staffMembers.length}', Icons.people_outline_rounded),
                        Container(width: 1, height: 24, color: Colors.white24),
                        _buildSummaryItem('Completed Tasks', '$completedTasks/$totalTasks', Icons.check_circle_outline_rounded),
                        Container(width: 1, height: 24, color: Colors.white24),
                        _buildSummaryItem('Pending Work', '$pendingTasks', Icons.pending_actions_rounded),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Department Filter Chips
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: departments.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final dept = departments[i];
                  final isSelected = dept == _selectedDeptFilter;
                  return ChoiceChip(
                    label: Text(dept),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) setState(() => _selectedDeptFilter = dept);
                    },
                    selectedColor: const Color(0xFF2563EB),
                    backgroundColor: Colors.white,
                    labelStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.textDark,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Staff Members List Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Department Staff (${filteredStaff.length})',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  'Read-only Compliance View',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Staff Cards
            ...filteredStaff.map((staff) => _buildStaffCard(staff)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 4),
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStaffCard(StaffMemberMonitorItem staff) {
    final initials = staff.name.split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: staff.deptColor.withValues(alpha: 0.12),
                child: Text(
                  initials,
                  style: GoogleFonts.plusJakartaSans(
                    color: staff.deptColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      staff.name,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${staff.role} â€¢ ${staff.employeeId}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: staff.complianceRate >= 0.9 ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${(staff.complianceRate * 100).toInt()}% Compliance',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: staff.complianceRate >= 0.9 ? const Color(0xFF15803D) : const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Checklist',
                      style: GoogleFonts.plusJakartaSans(fontSize: 10.5, color: AppColors.textMuted),
                    ),
                    Text(
                      staff.checklistStatus,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: staff.checklistStatus == 'Completed'
                            ? const Color(0xFF15803D)
                            : const Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shift Hours',
                      style: GoogleFonts.plusJakartaSans(fontSize: 10.5, color: AppColors.textMuted),
                    ),
                    Text(
                      staff.shift,
                      style: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textDark),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Tasks',
                      style: GoogleFonts.plusJakartaSans(fontSize: 10.5, color: AppColors.textMuted),
                    ),
                    Text(
                      '${staff.completedTasks} of ${staff.assignedTasks} Done',
                      style: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textDark),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF2563EB),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  textStyle: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                icon: const Icon(Icons.history_rounded, size: 15),
                label: const Text('Inspect Submitted Work'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SubmittedTasksScreen(state: widget.state),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
