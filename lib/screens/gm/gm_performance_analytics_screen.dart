import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/notification_button.dart';
import '../notifications_screen.dart';

class GmPerformanceAnalyticsScreen extends StatefulWidget {
  final AppState state;

  const GmPerformanceAnalyticsScreen({super.key, required this.state});

  @override
  State<GmPerformanceAnalyticsScreen> createState() => _GmPerformanceAnalyticsScreenState();
}

class _GmPerformanceAnalyticsScreenState extends State<GmPerformanceAnalyticsScreen> {
  String _selectedBranch = 'All Branches';
  String _dateRange = 'Last 7 Days';
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.state.loadGmAnalytics();
        if (widget.state.branches.isEmpty) {
          widget.state.refreshGmMonitoringBranches();
        }
        if (widget.state.departments.isEmpty) {
          widget.state.refreshGmMonitoringDepartments();
        }
        if (widget.state.gmDashboardData == null) {
          widget.state.refreshGmDashboard();
        }
      }
    });
  }

  Future<void> _triggerExportJob() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    final branchId = _selectedBranch == 'All Branches'
        ? null
        : widget.state.resolveBranchId(_selectedBranch);
    final job = await widget.state.createGmExportJob(
      format: 'xlsx',
      reports: const ['checklist', 'task', 'sop_compliance'],
      branchId: branchId,
    );
    if (!mounted) return;
    setState(() => _isExporting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          job != null
              ? 'Export Job #${job.id} (${job.format.toUpperCase()}) queued!'
              : 'Export request queued (offline / retry later).',
        ),
        backgroundColor: job != null ? const Color(0xFF16A34A) : const Color(0xFFD97706),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final branches = widget.state.branches;
        final departments = widget.state.departments;
        final summary = widget.state.gmSummaryModel;
        final matrix = widget.state.gmComplianceMatrix;

        final topBranches = branches.where((b) => b.isTopPerformance).toList();
        final atRiskDepartments = departments.where((d) => d.isAtRisk).toList();

        final selectedBranchVal =
            _selectedBranch == 'All Branches' ||
                    branches.any((b) => b.name == _selectedBranch)
                ? _selectedBranch
                : 'All Branches';

        final int pendingCount =
            summary?.operationalTaskPipeline.pending ?? widget.state.pendingTasksCount;
        final int completedCount =
            summary?.operationalTaskPipeline.completed ?? widget.state.completedTasksCount;
        final int totalTasks =
            summary?.operationalTaskPipeline.total ?? widget.state.totalTasksCount;
        final int overdueCount =
            summary?.operationalTaskPipeline.overdue ?? widget.state.overdueTasksCount;

        final double compliancePct =
            summary?.overallOverview.complianceRate.percentage ??
                ((matrix?['overall_compliance'] is num)
                    ? (matrix!['overall_compliance'] as num).toDouble()
                    : (departments.isNotEmpty
                        ? (departments
                                    .map((d) => d.performanceScore * 100)
                                    .reduce((a, b) => a + b) /
                                departments.length)
                        : 0.0));

        final String taskCompletionPct = totalTasks > 0
            ? '${((completedCount / totalTasks) * 100).toStringAsFixed(1)}%'
            : '0%';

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
          'Performance Analytics',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: _isExporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded, color: Colors.white),
            tooltip: 'Export Compliance Pack (XLSX)',
            onPressed: _isExporting ? null : _triggerExportJob,
          ),
          NotificationBellButton(
            count: widget.state.unreadNotifications,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => NotificationsScreen(state: widget.state)),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Filter Bar (Date range & Branch filter)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: selectedBranchVal,
                          style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textDark),
                          items: [
                            const DropdownMenuItem(value: 'All Branches', child: Text('All Branches')),
                            ...branches.map((b) => DropdownMenuItem(value: b.name, child: Text(b.name, overflow: TextOverflow.ellipsis))),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedBranch = val);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _dateRange,
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textDark),
                        items: const [
                          DropdownMenuItem(value: 'Today', child: Text('Today')),
                          DropdownMenuItem(value: 'Last 7 Days', child: Text('Last 7 Days')),
                          DropdownMenuItem(value: 'Month-to-Date', child: Text('Month-to-Date')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _dateRange = val);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Performance Benchmark Standard Legend
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Row(
                    children: [
                      Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(
                        '100% Top Performance',
                        style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(
                        '<85% At-Risk Performance',
                        style: GoogleFonts.plusJakartaSans(color: const Color(0xFFFCA5A5), fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Section: Top-Performing Branches
            _buildSectionHeader('Top-Performing Branches (100% Benchmark)'),
            const SizedBox(height: 8),
            if (topBranches.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Text(
                  'No branches currently meeting the 100% benchmark.',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: AppColors.textMuted),
                ),
              )
            else
              ...topBranches.map((b) => _buildTopEntityCard(
                    name: b.name,
                    location: b.location,
                    metric: '100% Compliance',
                    sub: '${b.completedTasks} Tasks Completed • Zero Overdue',
                    color: const Color(0xFF16A34A),
                    icon: Icons.workspace_premium_rounded,
                  )),
            const SizedBox(height: 16),

            // Section: Departments Requiring Attention (<85% At-Risk)
            _buildSectionHeader('Departments Requiring Attention (<85% At-Risk)'),
            const SizedBox(height: 8),
            if (departments.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Text(
                  'No departments configured on the server.',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: AppColors.textMuted),
                ),
              )
            else if (atRiskDepartments.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Text(
                  'All departments are performing above the 85% risk threshold.',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: AppColors.textMuted),
                ),
              )
            else
              ...atRiskDepartments.map((d) {
                final pct = (d.performanceScore * 100).round();
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECDD3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFE11D48), size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.name,
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: const Color(0xFF9F1239),
                              ),
                            ),
                            Text(
                              'Manager: ${d.managerName} â€¢ ${d.overdueTasks} Overdue Tasks â€¢ ${d.checklistStatus}',
                              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFFBE123C)),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: const Color(0xFFE11D48), borderRadius: BorderRadius.circular(6)),
                        child: Text(
                          '$pct%',
                          style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 16),

            // Branch-Wise Compliance Comparison
            _buildSectionHeader('Branch-Wise Compliance Overview'),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: branches.isEmpty
                  ? Text(
                      widget.state.isLoadingBranches
                          ? 'Loading branch compliance from API...'
                          : 'No branch compliance data returned from API.',
                      style: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: AppColors.textMuted),
                    )
                  : Column(
                      children: branches.map((b) {
                        final pct = (b.complianceRate * 100).round();
                        final isRisk = b.isAtRisk;
                        final isTop = b.isTopPerformance;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      b.name.split('-').first.trim(),
                                      style: GoogleFonts.plusJakartaSans(fontSize: 12.5, fontWeight: FontWeight.w700),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    '$pct%',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: isRisk
                                          ? const Color(0xFFDC2626)
                                          : isTop
                                              ? const Color(0xFF16A34A)
                                              : const Color(0xFF2563EB),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: b.complianceRate,
                                  minHeight: 7,
                                  backgroundColor: const Color(0xFFF1F5F9),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isRisk
                                        ? const Color(0xFFDC2626)
                                        : isTop
                                            ? const Color(0xFF16A34A)
                                            : const Color(0xFF2563EB),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
            const SizedBox(height: 16),

            // Operational Trends Grid (Live API Data)
            _buildSectionHeader('Operational Submission & Task Trends'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildTrendMetricCard(
                    title: 'Pending Tasks',
                    value: '$pendingCount',
                    subtitle: 'Out of $totalTasks total',
                    icon: Icons.hourglass_top_rounded,
                    color: const Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildTrendMetricCard(
                    title: 'Overdue Tasks',
                    value: '$overdueCount',
                    subtitle: '${branches.where((b) => b.overdueTasks > 0).length} branches affected',
                    icon: Icons.warning_rounded,
                    color: const Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildTrendMetricCard(
                    title: 'Overall Compliance',
                    value: '${compliancePct.toStringAsFixed(1)}%',
                    subtitle: '${departments.length} departments synced',
                    icon: Icons.task_alt_rounded,
                    color: const Color(0xFF0284C7),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildTrendMetricCard(
                    title: 'Task Completion',
                    value: taskCompletionPct,
                    subtitle: '$completedCount completed • ${widget.state.gmExportJobs.length} exports',
                    icon: Icons.fact_check_rounded,
                    color: const Color(0xFF16A34A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14.5,
        fontWeight: FontWeight.w800,
        color: AppColors.textDark,
      ),
    );
  }

  Widget _buildTopEntityCard({
    required String name,
    required String location,
    required String metric,
    required String sub,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13.5)),
                Text('$location â€¢ $sub', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
            child: Text(
              metric,
              style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textDark),
              ),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 4),
          Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textDark)),
          Text(subtitle, style: GoogleFonts.plusJakartaSans(fontSize: 10.5, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
