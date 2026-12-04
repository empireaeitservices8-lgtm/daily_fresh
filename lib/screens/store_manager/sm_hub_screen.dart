import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/sm_hub_models.dart';
import '../../models/task_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/dayfresh_logo.dart';
import '../../widgets/gm_state_views.dart';
import '../../widgets/notification_button.dart';
import '../../widgets/task_filter_bar.dart';
import '../staff/arears_report_screen.dart';
import '../staff/create_checklist_screen.dart';
import '../staff/display_management_screen.dart';
import '../gm/gm_task_creation_screen.dart';
import '../notifications_screen.dart';
import '../staff/registers_screen.dart';
import 'reports_hub_screen.dart';
import 'staff_monitoring_screen.dart';
import '../staff/submit_task_screen.dart';
import '../staff/task_details_screen.dart';

class SmHubScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenDrawer;

  const SmHubScreen({
    super.key,
    required this.state,
    required this.onOpenDrawer,
  });

  @override
  State<SmHubScreen> createState() => _SmHubScreenState();
}

class _SmHubScreenState extends State<SmHubScreen> with SingleTickerProviderStateMixin {
  late TabController _moduleTabController;
  final TaskFilterCriteria _taskFilterCriteria = TaskFilterCriteria();
  final TextEditingController _taskSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _moduleTabController = TabController(length: 3, vsync: this);
    _moduleTabController.addListener(_onModuleTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.state.smDashboardData == null && !widget.state.isLoadingSmDashboard) {
        widget.state.refreshSmDashboard();
      }
      if (widget.state.gmNotifications.isEmpty && !widget.state.isLoadingNotifications) {
        widget.state.loadGmNotifications();
      }
    });
  }

  void _onModuleTabChanged() {
    if (mounted) setState(() {});
    if (!_moduleTabController.indexIsChanging) {
      _fetchDataForTab(_moduleTabController.index);
    }
  }

  void _fetchDataForTab(int index) {
    if (index == 1) {
      widget.state.refreshSmEodReports();
    } else if (index == 2) {
      widget.state.refreshSmAuditReview();
    }
  }

  @override
  void dispose() {
    _moduleTabController.removeListener(_onModuleTabChanged);
    _moduleTabController.dispose();
    _taskSearchController.dispose();
    super.dispose();
  }

  void _showTaskCreationModal() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            backgroundColor: GmColors.primaryNavy,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              'Store Manager - Delegate Task',
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          body: GmTaskCreationScreen(
            state: widget.state,
            onOpenDrawer: widget.onOpenDrawer,
          ),
        ),
      ),
    );
  }

  void _pickOperationDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.state.selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime(2027),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: GmColors.primaryNavy,
              onPrimary: Colors.white,
              onSurface: GmColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      widget.state.setSelectedDate(picked);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Operation Date: ${DateFormat('yyyy-MM-dd').format(picked)} (Supervisor Back-dating Mode)',
          ),
          backgroundColor: GmColors.primaryNavy,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _requestArrearsOverrideDialog(String reportId, String reportName) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Request Arrears Override',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: GmColors.textDark,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Report: $reportName\nPolicy: 1:00 PM Next-Day Hardlocked',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: GmColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter reason for late checklist submission...',
                hintStyle: GoogleFonts.plusJakartaSans(fontSize: 12, color: GmColors.textLight),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: GmColors.primaryNavy, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: GmColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: GmColors.primaryNavy,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) return;
              Navigator.pop(ctx);
              final success = await widget.state.requestArrearsOverrideWithApi(
                arrearsId: reportId,
                reason: reason,
              );
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? 'Override request for "$reportName" submitted to GM HQ!'
                        : 'Offline mode: Override request saved locally.',
                  ),
                  backgroundColor: GmColors.primaryNavy,
                ),
              );
            },
            child: const Text('Submit Request', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _approveArrears(String reportId, String reportName) {
    widget.state.approveArrearsReport(reportId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: GmColors.statusSuccess,
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'SM Approved "$reportName" for submission.',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final user = widget.state.currentUser;
        final pendingTasks = widget.state.pendingTasks;
        final completedTasks = widget.state.submittedTasks;
        final completionPct = widget.state.progressPercentage;

        // 1. Explicit Loading State (Shimmer Skeleton)
        if (widget.state.isLoadingSmDashboard && widget.state.smDashboardData == null) {
          return const Scaffold(
            backgroundColor: GmColors.background,
            body: SafeArea(child: GmShimmerLoading()),
          );
        }

        // 2. Explicit Error State with Retry Button
        if (widget.state.smDashboardError != null && widget.state.smDashboardData == null) {
          return Scaffold(
            backgroundColor: GmColors.background,
            body: SafeArea(
              child: GmErrorStateView(
                title: 'Store Sync Failed',
                message: widget.state.smDashboardError!,
                onRetry: () => widget.state.refreshSmDashboard(forceRefresh: true),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: GmColors.background,
          body: SafeArea(
            child: RefreshIndicator(
              color: GmColors.secondaryBlue,
              backgroundColor: Colors.white,
              onRefresh: () => widget.state.refreshSmDashboard(forceRefresh: true),
              child: NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) => [
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        // 1. Header Bar: DayFresh Logo + SM Badge & Profile
                        _buildHeaderBar(user),

                        // 2. SM Branch Card & KPI Highlights
                        _buildStoreKpiCard(user, pendingTasks.length, completedTasks.length, completionPct),

                        // 3. 1:00 PM EOD Rule Notice Banner
                        _buildArrearsNoticeBanner(),

                        // 3b. Quick Operations Modules Strip (Mod 8, Mod 9, Staff Monitor, Reports)
                        _buildQuickNavStrip(),

                        const SizedBox(height: 8),

                        // 4. Module Navigation Tabs (Module A, Module B, Audit & Review)
                        _buildTabBar(),
                      ],
                    ),
                  ),
                ],
                body: TabBarView(
                  controller: _moduleTabController,
                  children: [
                    // Tab 1: Module A - Tasks Module (Random Pending, Completed, Task Creation)
                    _buildModuleATasksView(pendingTasks, completedTasks),

                    // Tab 2: Module B - Daily Checklist Module 1 - 7 (Pending, Completed, Arrears)
                    _buildModuleBDailyReportsView(),

                    // Tab 3: Section B - Audit & Review Dashboard
                    _buildAuditReviewDashboardView(),
                  ],
                ),
              ),
            ),
          ),
          floatingActionButton: _moduleTabController.index == 1
              ? FloatingActionButton.extended(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.assignment_add),
                  label: Text(
                    'Create Checklist',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateChecklistScreen(state: widget.state),
                      ),
                    );
                  },
                )
              : FloatingActionButton.extended(
                  backgroundColor: GmColors.primaryNavy,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_task_rounded),
                  label: Text(
                    'Delegate Task',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                  ),
                  onPressed: _showTaskCreationModal,
                ),
        );
      },
    );
  }

  // 1. Header Bar
  Widget _buildHeaderBar(dynamic user) {
    final isBackdated = !DateUtils.isSameDay(widget.state.selectedDate, DateTime.now());
    final dateStr = DateFormat('MMM d, yyyy').format(widget.state.selectedDate);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: GmColors.primaryNavy,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 26),
                onPressed: widget.onOpenDrawer,
                tooltip: 'Open Menu',
              ),
              const SizedBox(width: 4),
              const DayFreshLogo(scale: 0.9, isDarkBackground: true),
              const SizedBox(width: 8),

              // Store Manager Role Tag
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: GmColors.secondaryBlue,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'SM HQ',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),

              IconButton(
                icon: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 22),
                tooltip: 'Operation Date (Supervisor Back-dating)',
                onPressed: _pickOperationDate,
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
                tooltip: 'Refresh Store Sync',
                onPressed: () => widget.state.refreshSmDashboard(forceRefresh: true),
              ),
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
            ],
          ),
          if (isBackdated)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: GmColors.statusWarningBg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: GmColors.statusWarning.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.history_rounded, size: 14, color: GmColors.statusWarning),
                  const SizedBox(width: 6),
                  Text(
                    'Supervisor Back-dating Mode: $dateStr',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: GmColors.statusWarning,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // 2. SM Branch Card & KPI Highlights
  Widget _buildStoreKpiCard(dynamic user, int pendingCount, int completedCount, int progressPct) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
              CircleAvatar(
                radius: 20,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: Text(
                  user.initials,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Store Manager • ${user.storeBranch}',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 26),
                tooltip: 'Delegate New Task',
                onPressed: _showTaskCreationModal,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetricCol('Pending', '$pendingCount', Icons.pending_actions_rounded),
                Container(width: 1, height: 26, color: Colors.white.withValues(alpha: 0.2)),
                _buildMetricCol('Overdue', '${widget.state.overdueTasksCount}', Icons.warning_amber_rounded),
                Container(width: 1, height: 26, color: Colors.white.withValues(alpha: 0.2)),
                _buildMetricCol('Completed', '$completedCount', Icons.check_circle_rounded),
                Container(width: 1, height: 26, color: Colors.white.withValues(alpha: 0.2)),
                _buildMetricCol('Compliance', '$progressPct%', Icons.verified_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCol(String label, String value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 14),
            const SizedBox(width: 4),
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // 3. 1:00 PM Arrears Cutoff Rule Banner
  Widget _buildArrearsNoticeBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: GmColors.statusErrorBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GmColors.statusError.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_clock_rounded, color: GmColors.statusError, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily SOP 1:00 PM Next-Day Hardlock Policy',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: GmColors.statusError,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Checklists not submitted by 1:00 PM next day transition to Arrears (Hardlocked) and require Admin/GM override authorization.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: GmColors.textDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3b. Quick Operations Modules Strip (Mod 8, Mod 9, Staff Monitoring, Reports Hub)
  Widget _buildQuickNavStrip() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      height: 72,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildQuickActionPill(
            icon: Icons.photo_library_rounded,
            title: 'Section Displays',
            subtitle: 'Mod 8 • 10:00 AM',
            color: const Color(0xFF16A34A),
            bgColor: const Color(0xFFDCFCE7),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DisplayManagementScreen(state: widget.state),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          _buildQuickActionPill(
            icon: Icons.fact_check_rounded,
            title: 'Section Registers',
            subtitle: 'Mod 9 • 9 Types',
            color: const Color(0xFF2563EB),
            bgColor: const Color(0xFFEFF6FF),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RegistersScreen(state: widget.state),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          _buildQuickActionPill(
            icon: Icons.groups_rounded,
            title: 'Staff Monitoring',
            subtitle: '${widget.state.smStaffList.length} Team',
            color: const Color(0xFF7C3AED),
            bgColor: const Color(0xFFF3E8FF),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StaffMonitoringScreen(state: widget.state),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          _buildQuickActionPill(
            icon: Icons.folder_special_rounded,
            title: 'Reports Hub',
            subtitle: 'Modules 1–7',
            color: const Color(0xFFD97706),
            bgColor: const Color(0xFFFEF3C7),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReportsHubScreen(state: widget.state),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionPill({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 4. Tab Bar (Module A, Module B, Audit & Review)
  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: TabBar(
        controller: _moduleTabController,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        onTap: (index) => _fetchDataForTab(index),
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 4,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        labelColor: const Color(0xFF0F172A),
        unselectedLabelColor: const Color(0xFF64748B),
        labelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        unselectedLabelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        tabs: const [
          Tab(
            height: 36,
            child: Text(
              'Tasks (A)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Tab(
            height: 36,
            child: Text(
              'EOD Reports (B)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Tab(
            height: 36,
            child: Text(
              'Audit & Review',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // TAB 1: MODULE A - TASKS MODULE
  Widget _buildModuleATasksView(List<TaskItem> pendingTasks, List<TaskItem> completedTasks) {
    final allCombined = [...pendingTasks, ...completedTasks];
    final branchOptions = <String>{
      ...widget.state.branches.map((b) => b.name),
      ...allCombined.map((t) => t.branch).where((b) => b.trim().isNotEmpty),
    }.toList()
      ..sort();
    final departmentOptions = <String>{
      ...allCombined.map((t) => t.department).where((d) => d.trim().isNotEmpty),
    }.toList()
      ..sort();
    final employeeOptions = <String>{
      ...allCombined.map((t) => t.assignedTo).where((e) => e.trim().isNotEmpty),
      ...allCombined.map((t) => t.submitterName).where((e) => e.trim().isNotEmpty),
    }.toList()
      ..sort();

    final filteredPending = _taskFilterCriteria.apply(pendingTasks);
    final filteredCompleted = _taskFilterCriteria.apply(completedTasks);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      children: [
        // Action Card to Create Task
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.add_task_rounded, color: Color(0xFF2563EB)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Task Creation (Module A)',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      'Assign tasks to dept supervisors or floor associates',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _showTaskCreationModal,
                child: const Text('New Task'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Common Filter Options: Branch, Department, Date, Task, Employee, Task Status
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: CommonTaskFilterBar(
              criteria: _taskFilterCriteria,
              taskSearchController: _taskSearchController,
              branches: branchOptions,
              departments: departmentOptions,
              employees: employeeOptions,
              onChanged: () => setState(() {}),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Section: Random Tasks Pending (View & Submit Pending Tasks)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Random Tasks Pending (${filteredPending.length})',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: const Color(0xFFB45309),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Spreadsheet Sec A',
                style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w700, color: const Color(0xFFB45309)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (filteredPending.isEmpty)
          _buildEmptyCard('No pending tasks matching filters')
        else
          ...filteredPending.map((t) => _buildSmTaskPendingCard(t)),

        const SizedBox(height: 18),

        // Section: Task Completed (View Submitted Tasks - Read Only)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Task Completed (${filteredCompleted.length})',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: const Color(0xFF15803D),
              ),
            ),
            Text(
              'View Submitted Tasks (Not Editable)',
              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (filteredCompleted.isEmpty)
          _buildEmptyCard('No submitted tasks matching filters')
        else
          ...filteredCompleted.take(4).map((t) => _buildSmTaskCompletedCard(t)),
      ],
    );
  }

  Widget _buildSmTaskPendingCard(TaskItem task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.assignment_late_outlined, size: 16, color: Color(0xFFB45309)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  task.title,
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                task.time,
                style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (task.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              task.description,
              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textDark),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (task.requiresDmAcknowledgement && !task.dmAcknowledged) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Text(
                'Requires DM Acknowledge & Forward to Staff',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1D4ED8),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${task.branch} • ${task.department}',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  foregroundColor: const Color(0xFF2563EB),
                  side: const BorderSide(color: Color(0xFF2563EB)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TaskDetailsScreen(
                        task: task,
                        state: widget.state,
                      ),
                    ),
                  );
                },
                child: Text(
                  task.requiresDmAcknowledgement && !task.dmAcknowledged
                      ? 'Acknowledge'
                      : 'Details',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                icon: const Icon(Icons.send_rounded, size: 13),
                label: const Text('Submit', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SubmitTaskScreen(
                        task: task,
                        state: widget.state,
                      ),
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

  Widget _buildSmTaskCompletedCard(TaskItem task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Submitted ${task.submittedAt != null ? DateFormat('hh:mm a').format(task.submittedAt!) : task.time}',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.visibility_outlined, size: 18, color: Color(0xFF64748B)),
            tooltip: 'Review / Close submitted task',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TaskDetailsScreen(
                    task: task,
                    state: widget.state,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // TAB 2: MODULE B - DAILY CHECKLIST MODULE 1 - 7 (EOD REPORTS)
  Widget _buildModuleBDailyReportsView() {
    final isLoading = widget.state.isLoadingSmEodReports;
    final eodData = widget.state.smEodReportsData;
    final error = widget.state.smEodReportsError;

    if (isLoading && eodData == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: CircularProgressIndicator(color: GmColors.primaryNavy),
        ),
      );
    }

    if (error != null && eodData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: GmColors.statusError),
              const SizedBox(height: 12),
              Text(
                'Failed to load EOD reports',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                error,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: GmColors.primaryNavy),
                onPressed: () => widget.state.refreshSmEodReports(forceRefresh: true),
                icon: const Icon(Icons.refresh_rounded, size: 16, color: Colors.white),
                label: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    final cutoffTime = eodData?.cutoffTime ?? '13:00';
    final totalReports = eodData?.totalReports ?? eodData?.reports.length ?? 0;
    final reports = eodData?.reports ?? const <SmEodReportItem>[];

    return RefreshIndicator(
      color: GmColors.primaryNavy,
      onRefresh: () => widget.state.refreshSmEodReports(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        children: [
          // Header Card with Cutoff time & Total reports
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.access_time_filled_rounded, size: 18, color: Color(0xFFD97706)),
                        const SizedBox(width: 6),
                        Text(
                          'Cutoff Time: $cutoffTime',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFFCD34D)),
                      ),
                      child: Text(
                        '$totalReports Reports',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: const Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Daily Checklist Module 1 - 7 (EOD Operations Reports). Checklists not completed by 1:00 PM next day transition to Arrears.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: const Color(0xFF78350F),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Action Banner: Create SOP Checklist
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F2B48), Color(0xFF1E3A5F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.assignment_add, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Create SOP Checklist',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Create & configure daily operational checklist',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateChecklistScreen(state: widget.state),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(
                    'Create',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Reports List
          if (reports.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(32),
              margin: const EdgeInsets.only(top: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.assignment_turned_in_outlined, size: 48, color: Color(0xFF94A3B8)),
                  const SizedBox(height: 12),
                  Text(
                    'No EOD Reports',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'There are currently no end-of-day reports submitted for today.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: GmColors.primaryNavy),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => widget.state.refreshSmEodReports(forceRefresh: true),
                    icon: const Icon(Icons.refresh_rounded, size: 16, color: GmColors.primaryNavy),
                    label: const Text('Refresh', style: TextStyle(color: GmColors.primaryNavy)),
                  ),
                ],
              ),
            ),
          ] else ...[
            ...reports.map((report) => _buildLiveEodReportCard(report)),
          ],
        ],
      ),
    );
  }

  Widget _buildLiveEodReportCard(SmEodReportItem report) {
    final isCompleted = report.isCompleted;
    final isArrears = report.isArrears;

    Color badgeBg;
    Color badgeText;
    if (isCompleted) {
      badgeBg = const Color(0xFFDCFCE7);
      badgeText = const Color(0xFF15803D);
    } else if (isArrears) {
      badgeBg = const Color(0xFFFEE2E2);
      badgeText = const Color(0xFFB91C1C);
    } else {
      badgeBg = const Color(0xFFFEF3C7);
      badgeText = const Color(0xFFB45309);
    }

    final IconData icon = _getEodReportIcon(report.reportType);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isArrears ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: const Color(0xFF334155)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.reportType,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Submitter: ${report.submitter}${report.date.isNotEmpty ? ' • ${report.date}' : ''}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  report.status.toUpperCase(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: badgeText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.schedule_rounded, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    'Submitted: ${report.submissionTime}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  side: const BorderSide(color: Color(0xFF2563EB)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                icon: const Icon(Icons.visibility_outlined, size: 14, color: Color(0xFF2563EB)),
                label: Text(
                  report.action.isNotEmpty ? report.action : 'View Report',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF2563EB), fontWeight: FontWeight.w600),
                ),
                onPressed: () {
                  _showReportDetailsBottomSheet(report);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showReportDetailsBottomSheet(SmEodReportItem report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(_getEodReportIcon(report.reportType), color: GmColors.secondaryBlue, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Report #${report.id}',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: GmColors.textDark,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: report.isCompleted ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    report.status.toUpperCase(),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: report.isCompleted ? const Color(0xFF15803D) : const Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              report.reportType,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            _buildDetailRow('Submitter', report.submitter),
            _buildDetailRow('Submission Time', report.submissionTime),
            if (report.date.isNotEmpty) _buildDetailRow('Date', report.date),
            _buildDetailRow('Action', report.action),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: GmColors.primaryNavy,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  widget.state.setNavIndex(2); // Go to reports / checklists
                },
                child: Text(
                  report.action.isNotEmpty ? report.action : 'Inspect Report Details',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textMuted)),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark)),
        ],
      ),
    );
  }

  IconData _getEodReportIcon(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('invent')) return Icons.inventory_2_outlined;
    if (lower.contains('wareh')) return Icons.warehouse_outlined;
    if (lower.contains('sale')) return Icons.point_of_sale_outlined;
    if (lower.contains('produce') || lower.contains('fresh')) return Icons.eco_outlined;
    if (lower.contains('crm') || lower.contains('cust')) return Icons.support_agent_outlined;
    if (lower.contains('account') || lower.contains('cash')) return Icons.account_balance_wallet_outlined;
    if (lower.contains('hr') || lower.contains('staff')) return Icons.badge_outlined;
    return Icons.assignment_outlined;
  }

  IconData _getAuditLogIcon(String action) {
    final lower = action.toLowerCase();
    if (lower.contains('task')) return Icons.assignment_outlined;
    if (lower.contains('check')) return Icons.fact_check_outlined;
    if (lower.contains('override')) return Icons.lock_open_rounded;
    if (lower.contains('login') || lower.contains('auth')) return Icons.login_rounded;
    return Icons.history_rounded;
  }

  // TAB 3: SECTION B - AUDIT & REVIEW DASHBOARD
  Widget _buildAuditReviewDashboardView() {
    final isLoading = widget.state.isLoadingSmAuditReview;
    final auditData = widget.state.smAuditReviewData;
    final error = widget.state.smAuditReviewError;

    if (isLoading && auditData == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: CircularProgressIndicator(color: GmColors.primaryNavy),
        ),
      );
    }

    if (error != null && auditData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: GmColors.statusError),
              const SizedBox(height: 12),
              Text(
                'Failed to load Audit & Review data',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                error,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: GmColors.primaryNavy),
                onPressed: () => widget.state.refreshSmAuditReview(forceRefresh: true),
                icon: const Icon(Icons.refresh_rounded, size: 16, color: Colors.white),
                label: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    final totalLogs = auditData?.totalAuditLogs ?? auditData?.auditLogs.length ?? 0;
    final totalArrears = auditData?.totalArrears ?? auditData?.arrears.length ?? 0;
    final logs = auditData?.auditLogs ?? const <SmAuditLogItem>[];
    final arrears = auditData?.arrears ?? const <SmArrearsItem>[];

    return RefreshIndicator(
      color: GmColors.primaryNavy,
      onRefresh: () => widget.state.refreshSmAuditReview(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        children: [
          // Audit Overview Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Audit & Review Dashboard',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.textDark,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Text(
                            '$totalLogs Logs',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: totalArrears > 0 ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: totalArrears > 0 ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
                            ),
                          ),
                          child: Text(
                            '$totalArrears Arrears',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: totalArrears > 0 ? const Color(0xFFB91C1C) : const Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Live audit logs and unsubmitted checklist/task arrears monitoring.',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Section 1: Open Arrears
          _buildSectionHeader(
            'Open Arrears ($totalArrears)',
            totalArrears > 0 ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
            Icons.warning_amber_rounded,
          ),
          const SizedBox(height: 8),

          if (arrears.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF16A34A), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No open arrears. All department checklists and operational tasks are compliant.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: const Color(0xFF166534),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            ...arrears.map((item) => _buildLiveArrearsCard(item)),
          ],

          const SizedBox(height: 18),

          // Section 2: Audit Logs
          _buildSectionHeader(
            'Recent Audit Logs ($totalLogs)',
            const Color(0xFF2563EB),
            Icons.history_rounded,
          ),
          const SizedBox(height: 8),

          if (logs.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                'No audit activity recorded.',
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          ] else ...[
            ...logs.map((log) => _buildLiveAuditLogCard(log)),
          ],

          const SizedBox(height: 20),

          // Quick Navigation Links
          _buildAuditQuickLinks(),
        ],
      ),
    );
  }

  Widget _buildLiveArrearsCard(SmArrearsItem item) {
    final isChecklist = item.isChecklist;
    final isApproved = widget.state.isArrearsApproved('arr-${item.id}');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isApproved ? const Color(0xFF93C5FD) : const Color(0xFFFCA5A5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      isChecklist ? Icons.fact_check_outlined : Icons.assignment_late_outlined,
                      size: 16,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${item.source.toUpperCase()} ARREAR',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isApproved ? const Color(0xFFEFF6FF) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isApproved ? const Color(0xFFBFDBFE) : const Color(0xFFFECACA),
                  ),
                ),
                child: Text(
                  isApproved ? 'Approved' : item.status.toUpperCase(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isApproved ? const Color(0xFF1D4ED8) : const Color(0xFFB91C1C),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.reason.isNotEmpty ? item.reason : 'Unspecified arrear reason',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          if (item.date.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Date: ${item.date}',
              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!isApproved) ...[
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GmColors.statusError,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    textStyle: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  icon: const Icon(Icons.thumb_up_alt_outlined, size: 13),
                  label: const Text('SM Approve'),
                  onPressed: () => _approveArrears('arr-${item.id}', item.reason),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: GmColors.primaryNavy),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    textStyle: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  icon: const Icon(Icons.lock_open_rounded, size: 13, color: GmColors.primaryNavy),
                  label: const Text('Request Override', style: TextStyle(color: GmColors.primaryNavy)),
                  onPressed: () => _requestArrearsOverrideDialog('arr-${item.id}', '${item.source}: ${item.reason}'),
                ),
              ] else ...[
                Text(
                  'Override Granted / Approved',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1D4ED8),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveAuditLogCard(SmAuditLogItem log) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_getAuditLogIcon(log.action), size: 16, color: const Color(0xFF334155)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      log.action,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (log.timestamp.isNotEmpty)
                      Text(
                        log.timestamp,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                if (log.details.isNotEmpty)
                  Text(
                    log.details,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      color: const Color(0xFF475569),
                    ),
                  ),
                const SizedBox(height: 3),
                Text(
                  'By: ${log.user}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: GmColors.primaryNavy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditQuickLinks() {
    return Column(
      children: [
        // Quick Link to Staff & Department Monitoring
        InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => StaffMonitoringScreen(state: widget.state),
              ),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF5FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE9D5FF)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.groups_rounded, color: Color(0xFF7C3AED), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Staff & Department Monitoring',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: const Color(0xFF581C87),
                        ),
                      ),
                      Text(
                        'Track individual employee task counts, shift hours & daily checklist completion',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: const Color(0xFF7E22CE),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF7C3AED)),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Quick Link to Arrears Full Inspection
        InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ArearsReportScreen(
                  items: const [],
                  state: widget.state,
                  onNavigateToTab: (index) {
                    widget.state.setNavIndex(index);
                  },
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: [
                const Icon(Icons.analytics_outlined, color: Color(0xFF1D4ED8)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Detailed Arrears & Audit Report',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: const Color(0xFF1E3A8A),
                        ),
                      ),
                      Text(
                        'Review historical non-compliance logs & admin requests',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: const Color(0xFF3B82F6),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF1D4ED8)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, Color color, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyCard(String msg) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Center(
        child: Text(
          msg,
          style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textMuted),
        ),
      ),
    );
  }
}
