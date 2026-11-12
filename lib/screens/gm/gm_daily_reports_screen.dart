import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/operations_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/notification_button.dart';
import '../notifications_screen.dart';
import '../staff/create_checklist_screen.dart';

class GmDailyReportsScreen extends StatefulWidget {
  final AppState state;

  const GmDailyReportsScreen({super.key, required this.state});

  @override
  State<GmDailyReportsScreen> createState() => _GmDailyReportsScreenState();
}

class _GmDailyReportsScreenState extends State<GmDailyReportsScreen> {
  String _selectedBranch = 'All';
  final String _selectedDepartment = 'All';
  String _selectedStatus = 'All';
  bool _isLoading = false;
  String? _errorMessage;
  List<GmDailyReportSubmissionItem> _apiSubmissions = [];

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  Future<void> _fetchReports() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    int? branchId;
    if (_selectedBranch != 'All') {
      branchId = widget.state.resolveBranchId(_selectedBranch);
    }
    String? statusParam;
    if (_selectedStatus != 'All') {
      statusParam = _selectedStatus.toLowerCase();
    }

    try {
      final reports = await widget.state.loadGmDailyReports(
        branch: branchId,
        status: statusParam,
      );
      if (mounted) {
        setState(() {
          _apiSubmissions = reports;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load daily operations reports.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    List<GmDailyReportSubmissionItem> filtered = _apiSubmissions;

    if (_selectedBranch != 'All') {
      filtered = filtered
          .where((r) => r.branch.toLowerCase().contains(_selectedBranch.toLowerCase()))
          .toList();
    }

    if (_selectedDepartment != 'All') {
      filtered = filtered
          .where((r) => r.department
              .toLowerCase()
              .contains(_selectedDepartment.toLowerCase()))
          .toList();
    }

    if (_selectedStatus != 'All') {
      filtered = filtered
          .where((r) =>
              r.status.toLowerCase().contains(_selectedStatus.toLowerCase()))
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
          'Daily Operations Reports (Modules 1–7)',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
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
                  builder: (_) => CreateChecklistScreen(state: widget.state),
                ),
              );
            },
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
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Filter Control Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Operational Reports Monitoring',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      '1:00 PM Next-Day Cutoff Rule',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    // Branch Filter
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: widget.state.branches.any((b) => b.name == _selectedBranch) || _selectedBranch == 'All'
                                ? _selectedBranch
                                : 'All',
                            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textDark),
                            items: [
                              const DropdownMenuItem(value: 'All', child: Text('All Branches')),
                              ...widget.state.branches.map((b) => DropdownMenuItem(
                                value: b.name,
                                child: Text(b.name, overflow: TextOverflow.ellipsis),
                              )),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedBranch = val);
                                _fetchReports();
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Status Filter
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedStatus,
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 12, color: AppColors.textDark),
                          items: const [
                            DropdownMenuItem(
                                value: 'All', child: Text('All Status')),
                            DropdownMenuItem(
                                value: 'Submitted', child: Text('On-Time')),
                            DropdownMenuItem(
                                value: 'Arrears', child: Text('In Arrears')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedStatus = val);
                              _fetchReports();
                            }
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

          // Reports List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: GmColors.primaryNavy,
                    ),
                  )
                : _errorMessage != null && filtered.isEmpty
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
                              _errorMessage!,
                              style: GoogleFonts.plusJakartaSans(
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: _fetchReports,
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
                        onRefresh: _fetchReports,
                        child: filtered.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                                children: [
                                  Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFF1F5F9),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.assignment_turned_in_outlined,
                                            size: 40,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No Daily Operations Reports',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'The server returned 0 reports for today (1:00 PM cutoff). Pull to refresh or verify submissions.',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        ElevatedButton.icon(
                                          onPressed: _fetchReports,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: GmColors.primaryNavy,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                          ),
                                          icon: const Icon(Icons.refresh_rounded, size: 16, color: Colors.white),
                                          label: Text(
                                            'Refresh from Server',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                      final item = filtered[index];
                      final isApproved = widget.state.isArrearsApproved(item.id);
                      final formattedTime = DateFormat('MMM d â€¢ hh:mm a').format(item.submissionDate);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: item.isArrears && !isApproved
                                ? const Color(0xFFFCA5A5)
                                : const Color(0xFFF1F5F9),
                            width: item.isArrears && !isApproved ? 1.5 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 8,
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
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryGreen.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.moduleCode,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryGreen,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: item.isArrears
                                        ? (isApproved ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2))
                                        : const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.isArrears
                                        ? (isApproved ? 'GM APPROVED OVERRIDE' : 'PAST CUTOFF â€¢ ARREARS')
                                        : 'ON-TIME SUBMISSION',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: item.isArrears
                                          ? (isApproved ? const Color(0xFF16A34A) : const Color(0xFFDC2626))
                                          : const Color(0xFF16A34A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.reportTitle,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.branch} â€¢ ${item.department}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Submitted by ${item.submitter} at $formattedTime',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                color: AppColors.textDark.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                  icon: const Icon(Icons.description_outlined, size: 16, color: AppColors.textDark),
                                  label: Text(
                                    'Inspect Responses (${item.answers.length})',
                                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textDark, fontWeight: FontWeight.w600),
                                  ),
                                  onPressed: () => _openReportDetailsModal(context, item),
                                ),
                                if (item.isArrears && !isApproved) ...[
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF16A34A),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                                    label: const Text('Approve Arrears', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                    onPressed: () {
                                      widget.state.approveArrearsReport(item.id);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('GM approved arrears override for ${item.reportTitle}'),
                                          backgroundColor: const Color(0xFF16A34A),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
          ),
        ],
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
              builder: (_) => CreateChecklistScreen(state: widget.state),
            ),
          );
        },
      ),
    );
  }

  void _openReportDetailsModal(BuildContext context, GmDailyReportSubmissionItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, controller) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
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
                  Text(
                    item.reportTitle,
                    style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${item.branch} â€¢ Submitted by ${item.submitter}',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Form Answers & Evidence Verification:',
                    style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      controller: controller,
                      itemCount: item.answers.length,
                      separatorBuilder: (_, __) => const Divider(height: 16),
                      itemBuilder: (_, i) {
                        final ans = item.answers[i];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ans['q'] ?? '',
                              style: GoogleFonts.plusJakartaSans(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textDark),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              ans['a'] ?? '',
                              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFF16A34A), fontWeight: FontWeight.w600),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  if (item.attachedFiles.isNotEmpty) ...[
                    const Divider(),
                    Text('Attached Documents:', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    ...item.attachedFiles.map((f) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              const Icon(Icons.attach_file_rounded, size: 16, color: AppColors.primaryGreen),
                              const SizedBox(width: 4),
                              Text(f, style: const TextStyle(fontSize: 12, color: Color(0xFF2563EB))),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

