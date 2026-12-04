import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dayfresh_logo.dart';
import '../../widgets/notification_button.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/task_card.dart';
import 'arears_report_screen.dart';
import 'display_management_screen.dart';
import '../more_screen.dart';
import '../notifications_screen.dart';
import 'registers_screen.dart';
import 'submitted_tasks_screen.dart';
import 'task_details_screen.dart';

class DashboardScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenDrawer;
  final Function(int) onNavigateTab;

  const DashboardScreen({
    super.key,
    required this.state,
    required this.onOpenDrawer,
    required this.onNavigateTab,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoadingSummary = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchSummary();
      }
    });
  }

  Future<void> _fetchSummary() async {
    if (!mounted) return;
    setState(() => _isLoadingSummary = true);
    await Future.wait([
      widget.state.loadDashboardSummary(),
      widget.state.loadPendingTasks(),
      widget.state.loadStaffDisplayUpdates(),
      widget.state.loadStaffDailyOperations(),
      widget.state.loadStaffArrearsReport(),
    ]);
    if (mounted) {
      setState(() => _isLoadingSummary = false);
    }
  }

  void _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.state.selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime(2027),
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
      widget.state.setSelectedDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final onOpenDrawer = widget.onOpenDrawer;
    final onNavigateTab = widget.onNavigateTab;

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final formattedDate =
            DateFormat('MMMM d, yyyy').format(state.selectedDate);
        final pendingTasks = state.pendingTasks;

        return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 26),
          onPressed: onOpenDrawer,
        ),
        centerTitle: true,
        title: const DayFreshLogo(scale: 1.05),
        actions: [
          NotificationBellButton(
            count: state.unreadNotifications,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => NotificationsScreen(state: state)),
              );
            },
          ),
          IconButton(
            icon: CircleAvatar(
              radius: 14,
              backgroundColor: Colors.white,
              child: Text(
                state.currentUser.initials,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
            tooltip: 'Profile & Settings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MoreScreen(
                    state: state,
                    onOpenDrawer: onOpenDrawer,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primaryGreen,
        onRefresh: _fetchSummary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting & Date Section
            Text(
              'Good morning, ${state.currentUser.name.trim().split(RegExp(r'\s+')).first}!',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formattedDate,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                Row(
                  children: [
                    if (_isLoadingSummary)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryGreen),
                      ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _fetchSummary,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Icon(
                          Icons.refresh_rounded,
                          color: AppColors.primaryGreen,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _pickDate(context),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Icon(
                          Icons.calendar_month_outlined,
                          color: AppColors.textDark,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Employee ID, Branch, and Department Info Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.badge_outlined, size: 15, color: AppColors.primaryGreen),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${state.currentUser.employeeId}  •  ${state.currentUser.department}  •  ${state.currentUser.storeBranch.split(" - ").first}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Summary Stats 4 Cards Row
            Row(
              children: [
                StatCard(
                  label: 'Total',
                  trailingIcon: const Icon(
                    Icons.sync_alt_rounded,
                    size: 13,
                    color: AppColors.textDark,
                  ),
                  value: '${state.totalTasksCount}',
                  valueColor: AppColors.statTotal,
                  onTap: () => onNavigateTab(1),
                ),
                const SizedBox(width: 8),
                StatCard(
                  label: 'Pending',
                  value: '${state.pendingTasksCount}',
                  valueColor: AppColors.statPending,
                  onTap: () => onNavigateTab(1),
                ),
                const SizedBox(width: 8),
                StatCard(
                  label: 'Submitted',
                  value: '${state.submittedTasksCount}',
                  valueColor: AppColors.statSubmitted,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SubmittedTasksScreen(
                          state: state,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                StatCard(
                  label: 'Progress',
                  value: '${state.progressPercentage}%',
                  valueColor: AppColors.statProgress,
                ),
              ],
            ),

            // Live Operations & Health Metrics (/dashboard/summary/)
            if (state.liveSummary != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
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
                        Icon(
                          state.complianceTier == 'at_risk'
                              ? Icons.error_outline_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 16,
                          color: state.complianceTier == 'at_risk'
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF16A34A),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Operations Summary (Live)',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: state.complianceTier == 'at_risk'
                                ? const Color(0xFFFEF2F2)
                                : const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: state.complianceTier == 'at_risk'
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFF86EFAC),
                            ),
                          ),
                          child: Text(
                            state.staffDashboardData != null
                                ? '${state.staffDashboardData!.dailyChecklistOverview.completed.percentage.round()}% COMPLIANT'
                                : state.complianceTier.replaceAll('_', ' ').toUpperCase(),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: (state.staffDashboardData != null && state.staffDashboardData!.dailyChecklistOverview.arrears.count > 0) || state.complianceTier == 'at_risk'
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF16A34A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (state.staffDashboardData != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryMetric(
                              'Total SOP',
                              '${state.staffDashboardData!.dailyChecklistOverview.total}',
                              const Color(0xFF1E3A8A),
                            ),
                          ),
                          Expanded(
                            child: _buildSummaryMetric(
                              'Completed',
                              '${state.staffDashboardData!.dailyChecklistOverview.completed.count}',
                              const Color(0xFF16A34A),
                            ),
                          ),
                          Expanded(
                            child: _buildSummaryMetric(
                              'Pending',
                              '${state.staffDashboardData!.dailyChecklistOverview.pending.count}',
                              const Color(0xFFD97706),
                            ),
                          ),
                          Expanded(
                            child: _buildSummaryMetric(
                              'Registers',
                              '${state.staffDashboardData!.sectionRegisters.submitted}',
                              const Color(0xFF7C3AED),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryMetric(
                              'Queue',
                              '${state.pendingTasksQueueCount}',
                              const Color(0xFFD97706),
                            ),
                          ),
                          Expanded(
                            child: _buildSummaryMetric(
                              'Overdue',
                              '${state.overdueTasksCount}',
                              const Color(0xFFDC2626),
                            ),
                          ),
                          Expanded(
                            child: _buildSummaryMetric(
                              'Top Staff',
                              '${state.topPerformersCount}',
                              const Color(0xFF16A34A),
                            ),
                          ),
                          Expanded(
                            child: _buildSummaryMetric(
                              'At Risk',
                              '${state.atRiskStaffCount}',
                              const Color(0xFF9333EA),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Arrears & Overdue Notice Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFFD97706)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Arrears: ${state.arrearsCount} reports  •  ${state.overdueTasksCount} overdue task  •  10:00 AM cutoff active',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF9A3412),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ArearsReportScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'View',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFC2410C),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Operations Workflow Modules Grid
            Text(
              'Operations Workflow Modules',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _buildWorkflowModuleTile(
                    context: context,
                    code: 'Module A',
                    title: 'Tasks Module',
                    subtitle: 'Random & Scheduled',
                    icon: Icons.assignment_outlined,
                    accentColor: const Color(0xFF0C5D37),
                    onTap: () => onNavigateTab(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildWorkflowModuleTile(
                    context: context,
                    code: 'Module B',
                    title: 'Daily Checklist',
                    subtitle: '1-7 Department EOD',
                    icon: Icons.checklist_rtl_rounded,
                    accentColor: const Color(0xFFD97706),
                    onTap: () => onNavigateTab(2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildWorkflowModuleTile(
                    context: context,
                    code: 'Module 8',
                    title: 'Display Updates',
                    subtitle: '10:00 AM FEFO Cutoff',
                    icon: Icons.storefront_rounded,
                    accentColor: const Color(0xFF0284C7),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => const DisplayManagementScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildWorkflowModuleTile(
                    context: context,
                    code: 'Module 9',
                    title: 'Sections Registers',
                    subtitle: state.staffDashboardData != null
                        ? '${state.staffDashboardData!.sectionRegisters.submitted} Submitted'
                        : '9 Operational Types',
                    icon: Icons.fact_check_rounded,
                    accentColor: const Color(0xFF7C3AED),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => const RegistersScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // "Pending Tasks" and "View All ->" Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Pending Tasks',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (pendingTasks.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${pendingTasks.length}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                InkWell(
                  onTap: () => onNavigateTab(1),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View All',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: AppColors.textDark,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Pending Tasks List
            if (pendingTasks.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.check_circle_outline_rounded,
                        color: AppColors.statSubmitted, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'All Tasks Completed!',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Great job! There are no pending tasks right now.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: pendingTasks.length,
                itemBuilder: (context, index) {
                  final task = pendingTasks[index];
                  return TaskCard(
                    task: task,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TaskDetailsScreen(
                            task: task,
                            state: state,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),

            const SizedBox(height: 24),

            // Recent Activity & Submissions Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Activity & Submissions',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SubmittedTasksScreen(state: state),
                      ),
                    );
                  },
                  child: Text(
                    'History',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Recent Submissions Card
            if (state.submittedTasks.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.history_rounded,
                        color: AppColors.primaryGreen,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No Submissions Yet',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Completed tasks and daily reports will appear here.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < state.submittedTasks.take(3).length; i++) ...[
                      if (i > 0)
                        const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      _buildSubmittedRecentItem(
                        task: state.submittedTasks[i],
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TaskDetailsScreen(
                                task: state.submittedTasks[i],
                                state: state,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
      },
    );
}

  Widget _buildWorkflowModuleTile({
    required BuildContext context,
    required String code,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: accentColor, size: 18),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      code,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubmittedRecentItem({
    required TaskItem task,
    required VoidCallback onTap,
  }) {
    final formattedTime = task.submittedAt != null
        ? DateFormat('MMM d â€¢ hh:mm a').format(task.submittedAt!.toLocal())
        : (task.time.isNotEmpty ? task.time : 'Just now');
    final subtitleText = task.actionsTaken != null && task.actionsTaken!.isNotEmpty
        ? task.actionsTaken!
        : (task.discrepancyDetails != null && task.discrepancyDetails!.isNotEmpty
            ? task.discrepancyDetails!
            : '${task.branch} â€¢ ${task.department}');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: _buildRecentItem(
        title: task.title,
        subtitle: subtitleText,
        timestamp: formattedTime,
        icon: Icons.check_circle_rounded,
        iconColor: const Color(0xFF16A34A),
      ),
    );
  }

  Widget _buildRecentItem({
    required String title,
    required String subtitle,
    required String timestamp,
    required IconData icon,
    required Color iconColor,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Text(
          timestamp,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            color: AppColors.textLight,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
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
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
