import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import '../../providers/app_state.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/dayfresh_logo.dart';
import '../../widgets/gm_state_views.dart';
import '../../widgets/notification_button.dart';
import '../../widgets/task_badge.dart';
import 'gm_branch_monitoring_screen.dart';
import 'gm_daily_reports_screen.dart';
import 'gm_department_monitoring_screen.dart';
import 'gm_performance_analytics_screen.dart';
import 'gm_section_arrangement_screen.dart';
import 'gm_section_registers_screen.dart';
import 'gm_task_creation_screen.dart';
import '../notifications_screen.dart';
import '../staff/create_checklist_screen.dart';
import '../staff/task_details_screen.dart';

/// Corporate General Manager Dashboard
/// Conforms to Master Prompt UI/UX specifications:
/// - Palette: #F5F7FB background, #173B68 primary Navy, #2878D0 secondary blue
/// - States: Explicit Loading (shimmer), Error (retry button), Empty, and Success states
/// - Dio integration via AppState.refreshGmDashboard()
class GmDashboardScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenDrawer;

  const GmDashboardScreen({
    super.key,
    required this.state,
    required this.onOpenDrawer,
  });

  @override
  State<GmDashboardScreen> createState() => _GmDashboardScreenState();
}

class _GmDashboardScreenState extends State<GmDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (widget.state.gmDashboardData == null &&
            !widget.state.isLoadingGmDashboard) {
          widget.state.refreshGmDashboard();
        }
        if (widget.state.branches.isEmpty && !widget.state.isLoadingBranches) {
          widget.state.refreshGmMonitoringBranches();
        }
        if (widget.state.departments.isEmpty &&
            !widget.state.isLoadingDepartments) {
          widget.state.refreshGmMonitoringDepartments();
        }
        if (widget.state.gmNotifications.isEmpty &&
            !widget.state.isLoadingNotifications) {
          widget.state.loadGmNotifications();
        }
      }
    });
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
      widget.state.refreshGmDashboard(
        forceRefresh: true,
        date: DateFormat('yyyy-MM-dd').format(picked),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        backgroundColor: GmColors.background,
        appBar: AppBar(
          backgroundColor: GmColors.primaryNavy,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 26),
            onPressed: widget.onOpenDrawer,
          ),
          title: Row(
            children: [
              const DayFreshLogo(scale: 0.85, isDarkBackground: true),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: GmColors.secondaryBlue,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'GM HQ',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded,
                  color: Colors.white, size: 22),
              tooltip: 'Refresh Dashboard',
              onPressed: () => state.refreshGmDashboard(forceRefresh: true),
            ),
            NotificationBellButton(
              count: state.unreadNotifications,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NotificationsScreen(state: state),
                  ),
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
                    color: GmColors.primaryNavy,
                  ),
                ),
              ),
              tooltip: 'Profile & Scope',
              onPressed: () => state.setNavIndex(3),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: RefreshIndicator(
          color: GmColors.secondaryBlue,
          backgroundColor: Colors.white,
          onRefresh: () => Future.wait([
            state.refreshGmDashboard(forceRefresh: true),
            state.refreshGmMonitoringBranches(),
            state.refreshGmMonitoringDepartments(),
            state.loadGmNotifications(),
          ]),
          child: _buildBody(context),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(
                    backgroundColor: GmColors.primaryNavy,
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    title: Text(
                      'GM - Create New Task',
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
          },
          backgroundColor: GmColors.primaryNavy,
          icon: const Icon(Icons.add_task_rounded, color: Colors.white),
          label: Text(
            'Create Task',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final state = widget.state;

    // 1. Explicit Loading State (Shimmer Skeleton)
    if (state.isLoadingGmDashboard && state.gmDashboardData == null) {
      return const GmShimmerLoading();
    }

    // 2. Explicit Error State with Retry Button
    if (state.gmDashboardError != null && state.gmDashboardData == null) {
      return GmErrorStateView(
        title: 'Dashboard Sync Failed',
        message: state.gmDashboardError!,
        onRetry: () => state.refreshGmDashboard(forceRefresh: true),
      );
    }

    // 3. Success State
    return _buildSuccessDashboard(context);
  }

  Widget _buildSuccessDashboard(BuildContext context) {
    final state = widget.state;
    final formattedDate = DateFormat('MMMM d, yyyy').format(state.selectedDate);
    final branches = state.branches;
    final departments = state.departments;

    final summaryModel = state.gmSummaryModel;

    final int totalBranchesCount =
        summaryModel?.overallOverview.regionalBranches.count ?? branches.length;
    final String branchesStatus =
        summaryModel?.overallOverview.regionalBranches.status ?? 'Active';

    final int totalDepartmentsCount =
        summaryModel?.overallOverview.sopDepartments.count ??
            departments.length;
    final String deptsStatus =
        summaryModel?.overallOverview.sopDepartments.status ??
            (totalDepartmentsCount > 0 ? 'Optimal' : 'Needs Attention');

    final int totalStaffCount =
        summaryModel?.overallOverview.staffOnDuty.count ??
            branches.fold<int>(0, (sum, b) => sum + b.staffCount);
    final String staffStatus =
        summaryModel?.overallOverview.staffOnDuty.status ?? 'Roster';

    final double complianceRate =
        summaryModel?.overallOverview.complianceRate.percentage ?? 0.0;
    final String complianceStatus =
        summaryModel?.overallOverview.complianceRate.status ?? 'No Data';

    final int totalTasks =
        summaryModel?.operationalTaskPipeline.total ?? state.totalTasksCount;
    final int pendingTasks = summaryModel?.operationalTaskPipeline.pending ??
        state.pendingTasksCount;
    final int inProgressTasks =
        summaryModel?.operationalTaskPipeline.inProgress ??
            state.inProgressTasksCount;
    final int completedTasks =
        summaryModel?.operationalTaskPipeline.completed ??
            state.completedTasksCount;
    final int overdueTasks = summaryModel?.operationalTaskPipeline.overdue ??
        state.overdueTasksCount;

    // Filter tasks by selected level and order latest-first
    final currentLevel = state.gmLevelFilter;
    final filteredTasks = (currentLevel == 'All'
            ? List<TaskItem>.from(state.allTasks)
            : state.allTasks.where((t) {
                final level = t.executionLevel.toLowerCase();
                final target = currentLevel.toLowerCase();
                return level.contains(target.replaceAll('-level', ''));
              }).toList())
      ..sort((a, b) {
        final dateCmp = b.createdDate.compareTo(a.createdDate);
        if (dateCmp != 0) return dateCmp;
        return (b.rawId ?? 0).compareTo(a.rawId ?? 0);
      });

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Executive Header & Date Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Executive Operations Portal',
                      style: GmTypography.headerTitle,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${state.currentUser.storeBranch} • $formattedDate',
                      style: GmTypography.bodyText.copyWith(
                        color: GmColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _pickDate(context),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: GmColors.surfaceCard,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: GmColors.borderSubtle),
                    boxShadow: GmColors.cardShadow,
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    color: GmColors.primaryNavy,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // SECTION 1: EXECUTIVE SCOPE & KPI GRID (2x2)
          GmSectionHeader(
            title: 'Overall Overview',
            subtitle: 'Authorized enterprise scope & workforce health',
          ),
          Row(
            children: [
              Expanded(
                child: GmStatCard(
                  label: 'Regional Branches',
                  value: '$totalBranchesCount',
                  icon: Icons.storefront_rounded,
                  badgeText: branchesStatus,
                  badgeColor: branchesStatus == 'Active'
                      ? GmColors.statusSuccess
                      : GmColors.statusWarning,
                  badgeBg: branchesStatus == 'Active'
                      ? GmColors.statusSuccessBg
                      : GmColors.statusWarningBg,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GmBranchMonitoringScreen(state: state),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GmStatCard(
                  label: 'SOP Departments',
                  value: '$totalDepartmentsCount',
                  icon: Icons.category_rounded,
                  badgeText: deptsStatus,
                  badgeColor: deptsStatus == 'Needs Attention'
                      ? GmColors.statusWarning
                      : GmColors.statusInfo,
                  badgeBg: deptsStatus == 'Needs Attention'
                      ? GmColors.statusWarningBg
                      : GmColors.statusInfoBg,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            GmDepartmentMonitoringScreen(state: state),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(width: 0, height: 12),
          Row(
            children: [
              Expanded(
                child: GmStatCard(
                  label: 'Staff on Duty',
                  value: '$totalStaffCount',
                  icon: Icons.groups_rounded,
                  badgeText: staffStatus,
                  badgeColor: const Color(0xFF7C3AED),
                  badgeBg: const Color(0xFFF3E8FF),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GmBranchMonitoringScreen(state: state),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GmStatCard(
                  label: 'Compliance Rate',
                  value:
                      '${complianceRate.toStringAsFixed(complianceRate.truncateToDouble() == complianceRate ? 0 : 1)}%',
                  icon: Icons.verified_rounded,
                  badgeText: complianceStatus,
                  badgeColor: complianceStatus == 'At Risk'
                      ? GmColors.statusError
                      : GmColors.statusSuccess,
                  badgeBg: complianceStatus == 'At Risk'
                      ? GmColors.statusErrorBg
                      : GmColors.statusSuccessBg,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            GmPerformanceAnalyticsScreen(state: state),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // SECTION 2: OPERATIONAL TASK LIFECYCLE
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: GmColors.surfaceCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: GmColors.borderSubtle),
              boxShadow: GmColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Operational Task Pipeline',
                      style: GmTypography.cardTitle.copyWith(fontSize: 15),
                    ),
                    GestureDetector(
                      onTap: () => state.setNavIndex(1),
                      child: Text(
                        'View All ($totalTasks)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: GmColors.secondaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildPipelineCount(
                        'Total', '$totalTasks', GmColors.textDark),
                    _buildPipelineCount(
                        'Pending', '$pendingTasks', GmColors.statusWarning),
                    _buildPipelineCount('In Progress', '$inProgressTasks',
                        GmColors.secondaryBlue),
                    _buildPipelineCount(
                        'Completed', '$completedTasks', GmColors.statusSuccess),
                    _buildPipelineCount(
                        'Overdue', '$overdueTasks', GmColors.statusError),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // SECTION 3: QUICK MANAGEMENT ACTION SHORTCUTS
          GmSectionHeader(
            title: 'Operations Hub',
            subtitle: 'Direct management controls & monitoring desks',
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildCorporateActionPill(
                  label: 'Create Task',
                  icon: Icons.add_task_rounded,
                  isPrimary: true,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(
                            backgroundColor: GmColors.primaryNavy,
                            leading: IconButton(
                              icon: const Icon(Icons.arrow_back_rounded,
                                  color: Colors.white),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            title: Text(
                              'GM - Create New Task',
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          body: GmTaskCreationScreen(
                            state: state,
                            onOpenDrawer: widget.onOpenDrawer,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                _buildCorporateActionPill(
                  label: 'Create Checklist',
                  icon: Icons.assignment_add,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateChecklistScreen(state: state),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                _buildCorporateActionPill(
                  label: 'Branch Monitoring',
                  icon: Icons.storefront_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GmBranchMonitoringScreen(state: state),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                _buildCorporateActionPill(
                  label: 'Dept Monitoring',
                  icon: Icons.category_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            GmDepartmentMonitoringScreen(state: state),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                _buildCorporateActionPill(
                  label: 'Daily Reports',
                  icon: Icons.assignment_turned_in_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GmDailyReportsScreen(state: state),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                _buildCorporateActionPill(
                  label: 'Section Displays',
                  icon: Icons.photo_library_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            GmSectionArrangementScreen(state: state),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                _buildCorporateActionPill(
                  label: 'Section Registers',
                  icon: Icons.fact_check_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GmSectionRegistersScreen(state: state),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                _buildCorporateActionPill(
                  label: 'Analytics',
                  icon: Icons.insights_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            GmPerformanceAnalyticsScreen(state: state),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // SECTION 4: TASK PIPELINE & LEVEL FILTERING
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Delegated Tasks Pipeline',
                style: GmTypography.sectionTitle,
              ),
              GestureDetector(
                onTap: () => state.setNavIndex(1),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View All (${summaryModel?.delegatedTasksPipeline.total ?? filteredTasks.length})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: GmColors.secondaryBlue,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: GmColors.secondaryBlue,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Filter chips row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildLevelChip('All', state.gmLevelFilter == 'All', () {
                  state.setGmLevelFilter('All');
                }),
                const SizedBox(width: 8),
                _buildLevelChip(
                    'High-Level', state.gmLevelFilter == 'High-Level', () {
                  state.setGmLevelFilter('High-Level');
                }),
                const SizedBox(width: 8),
                _buildLevelChip('Mid-Level', state.gmLevelFilter == 'Mid-Level',
                    () {
                  state.setGmLevelFilter('Mid-Level');
                }),
                const SizedBox(width: 8),
                _buildLevelChip(
                    'Lower-Level', state.gmLevelFilter == 'Lower-Level', () {
                  state.setGmLevelFilter('Lower-Level');
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // List of filtered tasks or Empty State
          if (filteredTasks.isEmpty)
            GmEmptyStateView(
              title:
                  'No ${state.gmLevelFilter == 'All' ? '' : state.gmLevelFilter} Tasks',
              message:
                  'No tasks matching this filter currently exist. You can create a new task below.',
              actionLabel: 'Create Task Now',
              onAction: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                        backgroundColor: GmColors.primaryNavy,
                        leading: IconButton(
                          icon: const Icon(Icons.arrow_back_rounded,
                              color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        title: const Text('GM - Create Task',
                            style: TextStyle(color: Colors.white)),
                      ),
                      body: GmTaskCreationScreen(
                          state: state, onOpenDrawer: widget.onOpenDrawer),
                    ),
                  ),
                );
              },
            )
          else
            ...filteredTasks
                .take(2)
                .map((t) => _buildCorporateTaskCard(context, t)),

          const SizedBox(height: 18),

          // SECTION 5: DEPARTMENT PERFORMANCE BENCHMARKS
          GmSectionHeader(
            title: 'Department Performance',
            subtitle:
                'Real-time SOP compliance scores across ${departments.length} departments',
            actionText: 'View All (${departments.length})',
            onAction: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GmDepartmentMonitoringScreen(state: state),
                ),
              );
            },
          ),
          if (departments.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: GmColors.surfaceCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: GmColors.borderSubtle),
              ),
              child: Text(
                state.isLoadingDepartments
                    ? 'Loading department metrics from API...'
                    : 'No department metrics returned from API.',
                style:
                    GmTypography.bodyText.copyWith(color: GmColors.textMuted),
              ),
            )
          else
            ...departments.take(4).map((d) {
              final pct = (d.performanceScore * 100).round();
              final isTop = d.isTopPerformance;
              final isRisk = d.isAtRisk;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: GmColors.surfaceCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: GmColors.borderSubtle),
                  boxShadow: GmColors.cardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: d.accentColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(d.icon, color: d.accentColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.name,
                            style:
                                GmTypography.cardTitle.copyWith(fontSize: 13.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Lead: ${d.managerName} • ${d.pendingTasks} Pending Tasks',
                            style: GmTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isRisk
                            ? GmColors.statusErrorBg
                            : isTop
                                ? GmColors.statusSuccessBg
                                : GmColors.secondaryBlueLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$pct%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: isRisk
                              ? GmColors.statusError
                              : isTop
                                  ? GmColors.statusSuccess
                                  : GmColors.secondaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildPipelineCount(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GmTypography.caption,
        ),
      ],
    );
  }

  Widget _buildCorporateActionPill({
    required String label,
    required IconData icon,
    bool isPrimary = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isPrimary ? GmColors.primaryNavy : GmColors.surfaceCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isPrimary ? GmColors.primaryNavy : GmColors.borderSubtle,
          ),
          boxShadow: isPrimary ? GmColors.elevatedShadow : GmColors.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isPrimary ? Colors.white : GmColors.primaryNavy,
              size: 16,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isPrimary ? Colors.white : GmColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelChip(
      String label, bool isSelected, VoidCallback onSelected) {
    return InkWell(
      onTap: onSelected,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? GmColors.primaryNavy : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? GmColors.primaryNavy : GmColors.borderSubtle,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : GmColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildCorporateTaskCard(BuildContext context, TaskItem t) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: GmColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: GmColors.borderSubtle),
        boxShadow: GmColors.cardShadow,
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TaskDetailsScreen(task: t, state: widget.state),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      t.title,
                      style: GmTypography.cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: t.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${t.branch} • ${t.department}',
                style: GmTypography.bodyText.copyWith(fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  PriorityBadge(priority: t.priority),
                  const SizedBox(width: 6),
                  ExecutionLevelBadge(level: t.executionLevel),
                  const Spacer(),
                  Text(
                    'Assignee: ${t.assignedTo.split(' ').first}',
                    style: GmTypography.caption.copyWith(
                      color: GmColors.textDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
