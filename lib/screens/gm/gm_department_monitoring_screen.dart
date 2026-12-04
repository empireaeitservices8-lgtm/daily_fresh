import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/operations_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/notification_button.dart';
import '../staff/all_tasks_screen.dart';
import 'gm_daily_reports_screen.dart';
import 'gm_section_arrangement_screen.dart';
import 'gm_section_registers_screen.dart';
import '../notifications_screen.dart';

class GmDepartmentMonitoringScreen extends StatefulWidget {
  final AppState state;

  const GmDepartmentMonitoringScreen({super.key, required this.state});

  @override
  State<GmDepartmentMonitoringScreen> createState() => _GmDepartmentMonitoringScreenState();
}

class _GmDepartmentMonitoringScreenState extends State<GmDepartmentMonitoringScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'All';

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_onStateChanged);
    widget.state.refreshGmMonitoringDepartments();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.toLowerCase().trim();
    List<GmDepartmentInfo> departments = widget.state.departments;

    if (_statusFilter == 'Top') {
      departments = departments.where((d) => d.isTopPerformance).toList();
    } else if (_statusFilter == 'At-Risk') {
      departments = departments.where((d) => d.isAtRisk).toList();
    } else if (_statusFilter == 'Overdue') {
      departments = departments.where((d) => d.overdueTasks > 0).toList();
    }

    if (query.isNotEmpty) {
      departments = departments
          .where((d) =>
              d.name.toLowerCase().contains(query) ||
              d.managerName.toLowerCase().contains(query))
          .toList();
    }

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
          'Department SOP Monitoring',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          NotificationBellButton(
            count: widget.state.unreadNotifications,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NotificationsScreen(state: widget.state),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Filter & Search Header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'All Operational Departments (${widget.state.departments.length})',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      'SOP Compliance Tracking',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          style: GoogleFonts.plusJakartaSans(fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Search department or manager...',
                            prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.textLight),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 16),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _statusFilter,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                          items: const [
                            DropdownMenuItem(value: 'All', child: Text('All Departments')),
                            DropdownMenuItem(value: 'Top', child: Text('Top (100%)')),
                            DropdownMenuItem(value: 'At-Risk', child: Text('At-Risk (<85%)')),
                            DropdownMenuItem(value: 'Overdue', child: Text('Has Overdue')),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _statusFilter = val);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Departments List
          Expanded(
            child: widget.state.isLoadingDepartments
                ? const Center(
                    child: CircularProgressIndicator(
                      color: GmColors.primaryNavy,
                    ),
                  )
                : widget.state.departmentsError != null && departments.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 42,
                              color: AppColors.priorityHighText,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              widget.state.departmentsError!,
                              style: GoogleFonts.plusJakartaSans(
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed:
                                  widget.state.refreshGmMonitoringDepartments,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: GmColors.primaryNavy,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Retry Connection'),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        color: GmColors.primaryNavy,
                        onRefresh: widget.state.refreshGmMonitoringDepartments,
                        child: departments.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.all(32),
                                children: [
                                  const SizedBox(height: 40),
                                  Center(
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFF1F5F9),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.category_outlined,
                                            size: 40,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No Departments Configured',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'The server database currently has 0 operational departments.\nWhen departments are added to the backend, they will appear here.',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 20),
                                        ElevatedButton.icon(
                                          onPressed: widget.state
                                              .refreshGmMonitoringDepartments,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                GmColors.primaryNavy,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          icon: const Icon(
                                              Icons.refresh_rounded,
                                              size: 18),
                                          label:
                                              const Text('Refresh from Server'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: departments.length,
                                itemBuilder: (context, index) {
                                  final dept = departments[index];
                                  return _buildDepartmentCard(dept);
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentCard(GmDepartmentInfo dept) {
    final pct = (dept.performanceScore * 100).round();
    final bool isTop = dept.isTopPerformance;
    final bool isRisk = dept.isAtRisk;

    Color badgeColor;
    Color badgeTextColor;
    String badgeLabel;

    if (isTop) {
      badgeColor = const Color(0xFFDCFCE7);
      badgeTextColor = const Color(0xFF16A34A);
      badgeLabel = '100% TOP PERFORMANCE';
    } else if (isRisk) {
      badgeColor = const Color(0xFFFEE2E2);
      badgeTextColor = const Color(0xFFDC2626);
      badgeLabel = 'AT-RISK (<85%)';
    } else {
      badgeColor = const Color(0xFFEFF6FF);
      badgeTextColor = const Color(0xFF2563EB);
      badgeLabel = '$pct% COMPLIANT';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRisk ? const Color(0xFFFCA5A5) : const Color(0xFFF1F5F9),
          width: isRisk ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Department Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: dept.accentColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(dept.icon, color: dept.accentColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dept.name,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dept.managerPhone.isNotEmpty
                                ? 'Dept Manager: ${dept.managerName} (${dept.managerPhone})'
                                : 'Dept Manager: ${dept.managerName}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badgeLabel,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: badgeTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // SOP Status Badges Row (Checklist, Display, Register)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      _buildSopStatusRow(
                        label: 'Checklist Submission',
                        value: dept.checklistStatus,
                        isWarning: dept.checklistStatus.contains('Arrears'),
                      ),
                      const Divider(height: 12, color: Color(0xFFE2E8F0)),
                      _buildSopStatusRow(
                        label: 'Section Arrangement',
                        value: dept.sectionArrangementStatus,
                        isWarning: dept.sectionArrangementStatus.contains('Arrears') || dept.sectionArrangementStatus.contains('Delayed'),
                      ),
                      const Divider(height: 12, color: Color(0xFFE2E8F0)),
                      _buildSopStatusRow(
                        label: 'Section Registers',
                        value: dept.sectionRegisterStatus,
                        isWarning: false,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Tasks Counters: Assigned, Pending, Completed, Overdue
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatPill('Assigned', '${dept.assignedTasks}', const Color(0xFF0F172A)),
                _buildStatPill('Pending', '${dept.pendingTasks}', const Color(0xFFD97706)),
                _buildStatPill('Completed', '${dept.completedTasks}', const Color(0xFF16A34A)),
                _buildStatPill('Overdue', '${dept.overdueTasks}', const Color(0xFFDC2626)),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Bottom Action to inspect department details
          InkWell(
            onTap: () => _openDepartmentDetailsSheet(context, dept),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.assignment_turned_in_rounded, size: 16, color: AppColors.primaryGreen),
                      const SizedBox(width: 6),
                      Text(
                        'Inspect Department Tasks & Reports',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.primaryGreen),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSopStatusRow({required String label, required String value, required bool isWarning}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted),
        ),
        Row(
          children: [
            Icon(
              isWarning ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              size: 13,
              color: isWarning ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
            ),
            const SizedBox(width: 4),
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isWarning ? const Color(0xFFDC2626) : AppColors.textDark,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatPill(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  void _openDepartmentDetailsSheet(BuildContext context, GmDepartmentInfo dept) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: dept.accentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(dept.icon, color: dept.accentColor, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dept.name,
                          style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          dept.managerPhone.isNotEmpty
                              ? 'Manager: ${dept.managerName} (${dept.managerPhone})'
                              : 'Manager: ${dept.managerName}',
                          style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Department Quick Navigation',
                style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.assignment_rounded, color: AppColors.primaryGreen),
                title: Text('${dept.name} Assigned Tasks (${dept.assignedTasks})'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AllTasksScreen(state: widget.state, showBottomNav: false),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.checklist_rounded, color: Color(0xFF2563EB)),
                title: const Text('Daily Checklists (Modules 1â€“7)'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GmDailyReportsScreen(state: widget.state),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: Color(0xFFD97706)),
                title: const Text('Section Arrangement Submissions'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GmSectionArrangementScreen(state: widget.state),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.fact_check_rounded, color: Color(0xFF0284C7)),
                title: const Text('Section Registers Log (9 Registers)'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GmSectionRegistersScreen(state: widget.state),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

