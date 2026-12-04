import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/task_badge.dart';
import 'submit_task_screen.dart';

class TaskDetailsScreen extends StatefulWidget {
  final TaskItem task;
  final AppState state;

  const TaskDetailsScreen({
    super.key,
    required this.task,
    required this.state,
  });

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  late TaskItem _task;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchDetail();
      }
    });
  }

  Future<void> _fetchDetail() async {
    setState(() => _isLoading = true);
    try {
      final fresh = await widget.state.fetchTaskDetails(_task.id);
      if (mounted && fresh != null) {
        setState(() {
          _task = fresh;
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localCreated = _task.createdDate.toLocal();
    final localTarget = _task.targetExecutionDate.toLocal();
    final localDeadline = _task.deadline.toLocal();

    final createdFormatted =
        DateFormat('MMMM d, yyyy • hh:mm a').format(localCreated);
    final targetFormatted = (localTarget.hour == 0 && localTarget.minute == 0)
        ? DateFormat('MMMM d, yyyy').format(localTarget)
        : DateFormat('MMMM d, yyyy • hh:mm a').format(localTarget);
    final deadlineFormatted =
        DateFormat('MMMM d, yyyy • hh:mm a').format(localDeadline);

    final isSubmitted =
        _task.status == TaskStatus.submitted || _task.status == TaskStatus.completed;
    final isStaff =
        !widget.state.isGeneralManager && !widget.state.isStoreManager;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded,
              color: Colors.white, size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isSubmitted && isStaff ? 'Completed Task Log' : 'Task Details',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
            tooltip: 'Refresh Task Details',
            onPressed: _fetchDetail,
          ),
          if (!isStaff)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 22),
              tooltip: 'Delete Task',
              onPressed: _confirmDeleteTask,
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isLoading) ...[
              const LinearProgressIndicator(
                backgroundColor: Colors.transparent,
                color: AppColors.primaryGreen,
              ),
              const SizedBox(height: 12),
            ],
            // Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _task.department,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          PriorityBadge(priority: _task.priority),
                          const SizedBox(width: 6),
                          ExecutionLevelBadge(level: _task.executionLevel),
                          const SizedBox(width: 6),
                          StatusBadge(status: _task.status),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _task.title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _task.description,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      color: AppColors.textDark.withValues(alpha: 0.8),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Assignment Details Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Assignment & Execution Dates',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildDetailRow(
                    icon: Icons.storefront_rounded,
                    label: 'Assigned Branch',
                    value: _task.branchCode != null && _task.branchCode!.isNotEmpty
                        ? '${_task.branch} (${_task.branchCode})'
                        : _task.branch,
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildDetailRow(
                    icon: Icons.category_rounded,
                    label: 'Department',
                    value: _task.department,
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildDetailRow(
                    icon: Icons.layers_outlined,
                    label: 'Execution Level',
                    value: _task.executionLevel,
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildDetailRow(
                    icon: Icons.person_pin_rounded,
                    label: 'Assigned To',
                    value: _task.assignedTo,
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildDetailRow(
                    icon: Icons.supervisor_account_rounded,
                    label: 'Dispatched By',
                    value: _task.assignedBy,
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildDetailRow(
                    icon: Icons.event_available_rounded,
                    label: 'Created Date',
                    value: createdFormatted,
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildDetailRow(
                    icon: Icons.alarm_rounded,
                    label: 'Target Execution Date',
                    value: targetFormatted,
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildDetailRow(
                    icon: Icons.timer_off_outlined,
                    label: 'Strict Submission Deadline',
                    value: deadlineFormatted,
                    highlightColor: const Color(0xFFDC2626),
                  ),
                ],
              ),
            ),
            if (_task.assignments != null && _task.assignments!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Staff Dispatched & Assignments',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._task.assignments!.map((assignment) {
                      final assigneeName = assignment['assignee_name']?.toString() ?? 'Staff';
                      final assignedAtRaw = assignment['assigned_at']?.toString();
                      final assignedAt = assignedAtRaw != null
                          ? DateTime.tryParse(assignedAtRaw)?.toLocal()
                          : null;
                      final dateStr = assignedAt != null
                          ? DateFormat('MMM d, yyyy â€¢ hh:mm a').format(assignedAt)
                          : '';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.person_outline_rounded,
                                  size: 16, color: AppColors.primaryGreen),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    assigneeName,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  if (dateStr.isNotEmpty)
                                    Text(
                                      'Assigned: $dateStr',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Submission Requirements Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Submission Requirements',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildRequirementItem(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'Count Verification (SKUs)',
                    description:
                        'Verify current shelf count against inventory plan.',
                  ),
                  const SizedBox(height: 10),
                  _buildRequirementItem(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'Discrepancy Reporting',
                    description:
                        'Indicate whether discrepancies exist and record corrective remarks.',
                  ),
                  const SizedBox(height: 10),
                  _buildRequirementItem(
                    icon: Icons.camera_alt_outlined,
                    title: 'Photographic Proof & Documents',
                    description:
                        'Attach shelf photos, Excel sheets (.xlsx), or Word logs (.docx).',
                  ),
                ],
              ),
            ),
            // Submission Record if present
            if (isSubmitted ||
                _task.discrepancyDetails != null ||
                _task.actionsTaken != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Execution Record & Verification',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Recorded',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF16A34A)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_task.skuCount != null)
                      _buildDetailRow(
                        icon: Icons.inventory_2_rounded,
                        label: 'Audited SKU Count',
                        value: '${_task.skuCount} SKUs verified on floor',
                      ),
                    if (_task.discrepancyDetails != null) ...[
                      const Divider(height: 16, color: Color(0xFFF1F5F9)),
                      _buildDetailRow(
                        icon: Icons.warning_amber_rounded,
                        label: 'Discrepancy Notes',
                        value: _task.discrepancyDetails!,
                        highlightColor: const Color(0xFFD97706),
                      ),
                    ],
                    if (_task.actionsTaken != null) ...[
                      const Divider(height: 16, color: Color(0xFFF1F5F9)),
                      _buildDetailRow(
                        icon: Icons.verified_rounded,
                        label: 'Corrective Action Taken',
                        value: _task.actionsTaken!,
                        highlightColor: const Color(0xFF16A34A),
                      ),
                    ],
                    if (_task.executionSpeedLabel != null ||
                        _task.executionVarianceHours != null) ...[
                      const Divider(height: 16, color: Color(0xFFF1F5F9)),
                      _buildDetailRow(
                        icon: Icons.speed_rounded,
                        label: 'Execution Variance',
                        value: [
                          if (_task.executionSpeedLabel != null)
                            _task.executionSpeedLabel!,
                          if (_task.executionVarianceHours != null)
                            '${_task.executionVarianceHours!.toStringAsFixed(1)}h',
                        ].join(' • '),
                      ),
                    ],
                    if (_task.closureNote != null &&
                        _task.closureNote!.isNotEmpty) ...[
                      const Divider(height: 16, color: Color(0xFFF1F5F9)),
                      _buildDetailRow(
                        icon: Icons.lock_rounded,
                        label: _task.closedBy != null
                            ? 'GM Closure (${_task.closedBy})'
                            : 'GM Closure Note',
                        value: _task.closureNote!,
                        highlightColor: const Color(0xFF1E3A8A),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Action Buttons
            if (widget.state.isGeneralManager || widget.state.isStoreManager) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(
                            color: AppColors.primaryGreen, width: 1.5),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.manage_accounts_rounded,
                          color: AppColors.primaryGreen, size: 18),
                      label: Text(
                        widget.state.isStoreManager
                            ? (_task.requiresDmAcknowledgement && !_task.dmAcknowledged
                                ? 'Acknowledge & Forward'
                                : 'Forward / Assign')
                            : 'Reassign',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      onPressed: () => _showReassignModal(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: const Color(0xFF1E3A8A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 1,
                      ),
                      icon: const Icon(Icons.verified_user_rounded, size: 18),
                      label: Text(
                        'Close Task',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      onPressed: () => _showCloseTaskDialog(context),
                    ),
                  ),
                ],
              ),
              if (widget.state.isStoreManager && !isSubmitted) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 1,
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      'Submit Task Completion',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SubmitTaskScreen(
                            task: _task,
                            state: widget.state,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.tune_rounded,
                      size: 18, color: AppColors.textDark),
                  label: Text(
                    'Update Status / Details',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppColors.textDark,
                    ),
                  ),
                  onPressed: () => _showStatusUpdateDialog(context),
                ),
              ),
            ] else if (isSubmitted && isStaff) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.verified_rounded, color: Color(0xFF059669), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Completed • Read-Only Submission Log',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF065F46),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isSubmitted
                        ? const Color(0xFF16A34A)
                        : AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 1,
                  ),
                  icon: Icon(
                      isSubmitted
                          ? Icons.check_circle_rounded
                          : Icons.send_rounded,
                      size: 20),
                  label: Text(
                    isSubmitted
                        ? 'View Submission Record'
                        : 'Proceed to Submit Task',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () {
                    if (isSubmitted) {
                      Navigator.pop(context);
                    } else {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SubmitTaskScreen(
                            task: _task,
                            state: widget.state,
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
              if (!isSubmitted) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                          color: AppColors.primaryGreen, width: 1.5),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.verified_outlined,
                        color: AppColors.primaryGreen, size: 18),
                    label: Text(
                      'Quick Submit Proof (Auto-Timestamp)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    onPressed: () => _showQuickProofSubmitDialog(context),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  void _showReassignModal(BuildContext context) {
    String selectedLevel = _task.executionLevel;
    String selectedAssignee = _task.assignedTo;
    int? selectedAssigneeId = _task.assignedToId;
    bool isLoadingUsers = true;
    final noteController = TextEditingController();

    String levelParamFor(String lvl) =>
        lvl.toLowerCase().contains('lower') ? 'lower_level' : 'mid_level';

    Future<void> loadUsers(StateSetter setModalState) async {
      setModalState(() => isLoadingUsers = true);
      final users = await widget.state.loadGmAssignableUsers(
        branch: _task.branchId,
        department: _task.departmentId,
        level: levelParamFor(selectedLevel),
      );
      if (!mounted) return;
      setModalState(() {
        isLoadingUsers = false;
        if (users.isNotEmpty) {
          selectedAssignee = users.first.displayLabel;
          selectedAssigneeId = users.first.id;
        }
      });
    }

    bool triggeredInitialLoad = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            if (!triggeredInitialLoad) {
              triggeredInitialLoad = true;
              Future.microtask(() => loadUsers(setModalState));
            }
            final apiUsers = widget.state.assignableUsers;
            final assignees = <String>[
              ...apiUsers.map((u) => u.displayLabel),
              if (apiUsers.isEmpty && selectedAssignee.isNotEmpty) selectedAssignee,
            ];
            if (!assignees.contains(selectedAssignee) && assignees.isNotEmpty) {
              selectedAssignee = assignees.first;
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.state.isStoreManager
                            ? 'Acknowledge & Forward Task (DM)'
                            : 'Reassign Task (GM Permission)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Select Execution Level:',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(
                    children:
                        ['Mid-Level', 'Lower-Level'].map((lvl) {
                      final isSel = selectedLevel == lvl;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            label: Text(lvl,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: isSel
                                        ? Colors.white
                                        : AppColors.textDark)),
                            selected: isSel,
                            selectedColor: AppColors.primaryGreen,
                            onSelected: (val) {
                              if (val) {
                                setModalState(() => selectedLevel = lvl);
                                loadUsers(setModalState);
                              }
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text('Select Assignee:',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  if (isLoadingUsers)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: assignees.isNotEmpty ? selectedAssignee : null,
                      items: assignees
                          .map((a) => DropdownMenuItem(
                              value: a,
                              child:
                                  Text(a, style: const TextStyle(fontSize: 13))))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedAssignee = val;
                            final matched = apiUsers.where((u) => u.displayLabel == val);
                            selectedAssigneeId =
                                matched.isNotEmpty ? matched.first.id : null;
                          });
                        }
                      },
                      decoration: InputDecoration(
                        hintText: assignees.isEmpty ? 'No assignable users found' : null,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  const SizedBox(height: 14),
                  const Text('Reassignment Note:',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      hintText:
                          'e.g. Delegated to morning crew due to urgent audit schedule...',
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () async {
                        final note = noteController.text.trim();
                        if (selectedAssigneeId != null) {
                          await widget.state.acknowledgeTaskWithApi(
                            taskId: _task.id,
                            assignedToUserId: selectedAssigneeId!,
                            assignedToName: selectedAssignee,
                          );
                        }
                        widget.state.reassignTask(
                          taskId: _task.id,
                          newAssignee: selectedAssignee,
                          newExecutionLevel: selectedLevel,
                          note: note,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Task reassigned to $selectedAssignee ($selectedLevel)'),
                              backgroundColor: const Color(0xFF16A34A),
                            ),
                          );
                        }
                      },
                      child: const Text('Confirm Reassignment',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showQuickProofSubmitDialog(BuildContext context) {
    final detailsController = TextEditingController(
      text: 'Completed task requirements and verified in department.',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Submit Task Proof',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Submits completion details directly to server (/tasks/${_task.rawId ?? _task.id}/submit/) with automatic server timestamp.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: detailsController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter completion details...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final details = detailsController.text.trim();
              if (details.isEmpty) return;
              Navigator.pop(ctx);
              final ok = await widget.state.submitTaskProofWithApi(
                taskId: _task.id,
                details: details,
              );
              await _fetchDetail();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Task proof submitted & timestamped'
                          : 'Saved offline; queued for sync',
                    ),
                    backgroundColor: ok
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFD97706),
                  ),
                );
              }
            },
            child: const Text('Submit Proof'),
          ),
        ],
      ),
    );
  }

  void _showCloseTaskDialog(BuildContext context) {
    final noteController = TextEditingController(
      text: 'Reviewed submission photos and variance report. Approved and closed by GM.',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Close Task (GM Closure)',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Confirm task closure and record review note:',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter closure note...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final note = noteController.text.trim();
              Navigator.pop(ctx);
              await widget.state.closeGmTaskWithApi(
                taskId: _task.id,
                closureNote: note.isNotEmpty
                    ? note
                    : 'Approved and closed by GM.',
              );
              await _fetchDetail();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Task closed by GM and notifications sent'),
                    backgroundColor: Color(0xFF16A34A),
                  ),
                );
              }
            },
            child: const Text('Close Task'),
          ),
        ],
      ),
    );
  }

  void _showStatusUpdateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return SimpleDialog(
          title: Text(
            'Update Task Status',
            style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700, fontSize: 16),
          ),
          children: [
            SimpleDialogOption(
              onPressed: () {
                widget.state.updateTaskStatus(_task.id, TaskStatus.pending);
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: const Row(
                children: [
                  Icon(Icons.hourglass_top_rounded,
                      color: Color(0xFFD97706), size: 18),
                  SizedBox(width: 10),
                  Text('Mark as Pending'),
                ],
              ),
            ),
            SimpleDialogOption(
              onPressed: () {
                widget.state.updateTaskStatus(_task.id, TaskStatus.inProgress);
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: const Row(
                children: [
                  Icon(Icons.play_circle_outline_rounded,
                      color: Color(0xFF2563EB), size: 18),
                  SizedBox(width: 10),
                  Text('Mark as In Progress'),
                ],
              ),
            ),
            SimpleDialogOption(
              onPressed: () async {
                final nav = Navigator.of(context);
                Navigator.pop(ctx);
                await widget.state.submitTask(
                  taskId: _task.id,
                  skuCount: _task.skuCount ?? 0,
                  discrepancyFound: false,
                  actionsTaken: 'Completed directly from Task Details',
                );
                nav.pop();
              },
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded,
                      color: Color(0xFF16A34A), size: 18),
                  SizedBox(width: 10),
                  Text('Mark as Completed (Submit)'),
                ],
              ),
            ),
            SimpleDialogOption(
              onPressed: () {
                widget.state.updateTaskStatus(_task.id, TaskStatus.overdue);
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: Color(0xFFDC2626), size: 18),
                  SizedBox(width: 10),
                  Text('Mark as Overdue'),
                ],
              ),
            ),
            const Divider(height: 16),
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(ctx);
                _confirmDeleteTask();
              },
              child: const Row(
                children: [
                  Icon(Icons.delete_forever_rounded,
                      color: Color(0xFFDC2626), size: 18),
                  SizedBox(width: 10),
                  Text('Delete Task', style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _confirmDeleteTask() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.delete_forever_rounded, color: Color(0xFFDC2626)),
            const SizedBox(width: 8),
            Text(
              'Delete Task',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${_task.title}"? This will permanently remove the task.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await widget.state.deleteTask(_task.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? 'Task "${_task.title}" deleted successfully.' : 'Task removed locally.',
          ),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
      Navigator.pop(context);
    }
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? highlightColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: highlightColor ?? AppColors.textMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  color: highlightColor ?? AppColors.textDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRequirementItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primaryGreen),
        const SizedBox(width: 10),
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
                description,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
