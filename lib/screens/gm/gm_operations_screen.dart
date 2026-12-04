import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/notification_button.dart';
import 'gm_branch_monitoring_screen.dart';
import 'gm_daily_reports_screen.dart';
import 'gm_department_monitoring_screen.dart';
import 'gm_performance_analytics_screen.dart';
import 'gm_section_arrangement_screen.dart';
import 'gm_section_registers_screen.dart';
import '../notifications_screen.dart';
import '../staff/create_checklist_screen.dart';

class GmOperationsScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenDrawer;

  const GmOperationsScreen({
    super.key,
    required this.state,
    required this.onOpenDrawer,
  });

  @override
  State<GmOperationsScreen> createState() => _GmOperationsScreenState();
}

class _GmOperationsScreenState extends State<GmOperationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.state.refreshGmOperationsHub();
        widget.state.refreshGmMonitoringBranches();
        widget.state.refreshGmMonitoringDepartments();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final branchCount = state.branches.length;
        final deptCount = state.departments.length;

        final branchBadge = state.isLoadingBranches
            ? 'Loading...'
            : '$branchCount ${branchCount == 1 ? 'Branch Active' : 'Branches Active'}';
        final branchSubtitle = state.isLoadingBranches
            ? 'Loading authorized regional branches...'
            : 'Monitor compliance, tasks, and department breakdown across $branchCount ${branchCount == 1 ? 'authorized branch' : 'regional branches'}.';

        final deptBadge = state.isLoadingDepartments
            ? 'Loading...'
            : '$deptCount ${deptCount == 1 ? 'Department' : 'Departments'}';
        final deptSubtitle = state.isLoadingDepartments
            ? 'Loading departmental compliance metrics...'
            : 'Track department managers, SOP task execution, and departmental compliance scores.';

        return Scaffold(
          backgroundColor: GmColors.background,
          appBar: AppBar(
            backgroundColor: GmColors.primaryNavy,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 26),
              onPressed: widget.onOpenDrawer,
            ),
            title: Text(
              'Operations & Monitoring Hub',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_task_rounded, color: Colors.white, size: 22),
                tooltip: 'Create SOP Checklist',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreateChecklistScreen(state: state),
                    ),
                  );
                },
              ),
              NotificationBellButton(
                count: state.unreadNotifications,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => NotificationsScreen(state: state)),
                  );
                },
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: RefreshIndicator(
            color: GmColors.primaryNavy,
            onRefresh: () async {
              await Future.wait([
                state.refreshGmMonitoringBranches(),
                state.refreshGmMonitoringDepartments(),
              ]);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Analytics Shortcut Banner
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => GmPerformanceAnalyticsScreen(state: state)),
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE11D48).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.insights_rounded, color: Color(0xFFFB7185), size: 26),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Performance Analytics & Benchmarks',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$branchCount ${branchCount == 1 ? 'branch' : 'branches'} • $deptCount ${deptCount == 1 ? 'department' : 'departments'} monitored.',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: Colors.white70, size: 22),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text(
                    'Operations Management Desks',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Desk 1: Branches Overview
                  _buildOperationModuleCard(
                    context: context,
                    title: 'Branch Management & Monitoring',
                    subtitle: branchSubtitle,
                    badge: branchBadge,
                    badgeColor: const Color(0xFFEFF6FF),
                    badgeTextColor: const Color(0xFF1D4ED8),
                    icon: Icons.storefront_rounded,
                    iconColor: const Color(0xFF2563EB),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => GmBranchMonitoringScreen(state: state)),
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  // Desk 2: Department Monitoring
                  _buildOperationModuleCard(
                    context: context,
                    title: 'Department Overview & Monitoring',
                    subtitle: deptSubtitle,
                    badge: deptBadge,
                    badgeColor: const Color(0xFFF0FDF4),
                    badgeTextColor: const Color(0xFF16A34A),
                    icon: Icons.category_rounded,
                    iconColor: const Color(0xFF16A34A),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => GmDepartmentMonitoringScreen(state: state)),
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  // Desk 3: Daily Operations Reports (Modules 1-7)
                  _buildOperationModuleCard(
                    context: context,
                    title: 'Daily Operations Reports (Modules 1–7)',
                    subtitle: 'Inventory, Warehouse, Sales, CRM, Accounts, HR, and Store Manager daily submissions.',
                    badge: '1:00 PM Cutoff',
                    badgeColor: const Color(0xFFFEF3C7),
                    badgeTextColor: const Color(0xFFD97706),
                    icon: Icons.folder_special_rounded,
                    iconColor: const Color(0xFFD97706),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => GmDailyReportsScreen(state: state)),
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  // Desk 4: Section Arrangement Monitoring (Module 8)
                  _buildOperationModuleCard(
                    context: context,
                    title: 'Section Arrangement Monitoring (Module 8)',
                    subtitle: 'Review morning shelf and gondola photographs under the strict 10:00 AM cutoff rule.',
                    badge: '10:00 AM Cutoff',
                    badgeColor: const Color(0xFFF3E8FF),
                    badgeTextColor: const Color(0xFF7C3AED),
                    icon: Icons.photo_library_rounded,
                    iconColor: const Color(0xFF7C3AED),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => GmSectionArrangementScreen(state: state)),
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  // Desk 5: Section Registers Monitoring (Module 9)
                  _buildOperationModuleCard(
                    context: context,
                    title: 'Section Registers Monitoring (Module 9)',
                    subtitle: 'Inspect Wastage, FEFO Tracker, Stock-Out, Complaints, Inward, Outward & Disposal logs.',
                    badge: 'Audit Log Desk',
                    badgeColor: const Color(0xFFE0F2FE),
                    badgeTextColor: const Color(0xFF0284C7),
                    icon: Icons.fact_check_rounded,
                    iconColor: const Color(0xFF0284C7),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => GmSectionRegistersScreen(state: state)),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: GmColors.primaryNavy,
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
                  builder: (_) => CreateChecklistScreen(state: state),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildOperationModuleCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
    required Color badgeTextColor,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: badgeColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: badgeTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textLight, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
