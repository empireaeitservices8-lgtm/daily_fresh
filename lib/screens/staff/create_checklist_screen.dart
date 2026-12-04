import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../models/checklist_model.dart';
import '../../providers/app_state.dart';
import '../../services/offline_sync_service.dart';
import '../../theme/app_theme.dart';
import 'checklist_success_screen.dart';

/// Screen for creating and submitting a daily EOD checklist / report from the Staff Interface
/// Designed in strict compliance with Module B (Daily Checklist Modules 1 - 7)
class CreateChecklistScreen extends StatefulWidget {
  final AppState state;
  final Function(ChecklistItem newItem)? onChecklistCreated;
  final String? initialDepartment;

  const CreateChecklistScreen({
    super.key,
    required this.state,
    this.onChecklistCreated,
    this.initialDepartment,
  });

  @override
  State<CreateChecklistScreen> createState() => _CreateChecklistScreenState();
}

class _CreateChecklistScreenState extends State<CreateChecklistScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _detailsController;
  late String _selectedDepartment;
  late DateTime _operationDate;
  late final DateTime _submissionDate;

  late List<ChecklistSubItem> _checkpoints;
  final List<String> _attachedFiles = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _submissionDate = DateTime.now();
    _operationDate = DateTime.now();

    // Auto-detect staff department or default to Store
    final userDept =
        widget.initialDepartment ?? widget.state.currentUser.department;
    if (DepartmentChecklistTemplates.departments.contains(userDept)) {
      _selectedDepartment = userDept;
    } else {
      _selectedDepartment = 'Store';
    }

    _titleController = TextEditingController(
      text: DepartmentChecklistTemplates.getDefaultReportNameForDepartment(
          _selectedDepartment),
    );
    _detailsController = TextEditingController();

    _loadCheckpointsForDepartment(_selectedDepartment);
  }

  void _loadCheckpointsForDepartment(String dept) {
    setState(() {
      _checkpoints =
          DepartmentChecklistTemplates.getSopCheckpointsForDepartment(dept);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  void _pickOperationDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _operationDate,
      firstDate: DateTime(2023),
      lastDate: DateTime.now().add(const Duration(days: 1)),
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
      setState(() {
        _operationDate = picked;
      });
    }
  }

  void _showAddCustomCheckpointDialog() {
    final checkpointController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Add Custom Checkpoint',
            style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700, fontSize: 16),
          ),
          content: TextField(
            controller: checkpointController,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Inspection Task / SOP Check',
              hintText: 'e.g. Hand sanitizers refilled at entrance',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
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
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                final text = checkpointController.text.trim();
                if (text.isNotEmpty) {
                  setState(() {
                    _checkpoints.add(
                      ChecklistSubItem(
                        id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
                        title: text,
                      ),
                    );
                  });
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Add Checkpoint'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _attachPhoto() async {
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo != null && mounted) {
        setState(() {
          _attachedFiles.add(photo.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick photo: $e')),
        );
      }
    }
  }

  Future<void> _attachDocument(String extension) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [extension, 'pdf', 'csv'],
      );
      if (files.isNotEmpty && mounted) {
        final name = files.first.path ?? files.first.name;
        setState(() {
          _attachedFiles.add(name);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick document: $e')),
        );
      }
    }
  }

  void _handleSave({required bool submitNow}) async {
    if (_isSubmitting) return;

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a checklist title or report name'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    if (submitNow) {
      final unanswered = _checkpoints.where((c) => c.answer == null).toList();
      if (unanswered.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Please complete all checkpoints (${unanswered.length} remaining)'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    final String generatedId = 'chk-${DateTime.now().millisecondsSinceEpoch}';
    final user = widget.state.currentUser;

    final dueTimeStr = '11:00 PM';

    final newItem = ChecklistItem(
      id: generatedId,
      title: title,
      section: _selectedDepartment,
      dueTime: dueTimeStr,
      description: _detailsController.text.trim().isNotEmpty
          ? _detailsController.text.trim()
          : 'Department daily operational audit checklist.',
      status: submitNow ? ChecklistStatus.completed : ChecklistStatus.pending,
      notes: _detailsController.text.trim(),
      subItems: _checkpoints,
      branch: user.storeBranch,
      submitterName: '${user.name} (${user.username})',
      submissionDate: _submissionDate,
      operationDate: _operationDate,
      challenges: _detailsController.text.trim(),
      photos: _attachedFiles,
      attachments: _attachedFiles,
      submittedAt: submitNow ? DateTime.now() : null,
    );

    // Enqueue in offline sync queue
    OfflineSyncService().enqueueSubmission(
      type: OfflineItemType.dailyChecklist,
      title: newItem.title,
      submitter: user.name,
      payload: {
        'id': generatedId,
        'department': _selectedDepartment,
        'branch': user.storeBranch,
        'operationDate': _operationDate.toIso8601String(),
        'submissionDate': _submissionDate.toIso8601String(),
        'isCompleted': submitNow,
        'completedCount': newItem.completedSubItemCount,
        'totalCount': newItem.totalSubItemCount,
        'challenges': _detailsController.text.trim(),
      },
    );

    // Call API service asynchronously if online
    try {
      widget.state.apiService.submitChecklist(
        checklistId: generatedId,
        data: {
          'title': newItem.title,
          'department': _selectedDepartment,
          'branch': user.storeBranch,
          'operation_date': DateFormat('yyyy-MM-dd').format(_operationDate),
          'submitter': user.username,
          'status': submitNow ? 'completed' : 'pending',
          'details': _detailsController.text.trim(),
          'checkpoints': _checkpoints
              .map((c) => {
                    'title': c.title,
                    'answer': c.answer?.name ?? 'pending',
                    'note': c.note ?? '',
                  })
              .toList(),
        },
      );
    } catch (_) {}

    widget.onChecklistCreated?.call(newItem);

    setState(() => _isSubmitting = false);

    if (submitNow) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (ctx) => ChecklistSuccessScreen(
            item: newItem,
            onViewSubmitted: () => Navigator.pop(ctx),
            onClose: () => Navigator.pop(ctx),
          ),
        ),
      );
    } else {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('EOD Checklist "$title" saved as Pending!'),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.state.currentUser;
    final submissionDateStr =
        DateFormat('MMMM d, yyyy â€¢ hh:mm a').format(_submissionDate);
    final operationDateStr = DateFormat('MMMM d, yyyy').format(_operationDate);

    final answeredCount = _checkpoints.where((c) => c.answer != null).length;
    final passedCount =
        _checkpoints.where((c) => c.answer == ChecklistAnswer.yes).length;
    final issuesCount =
        _checkpoints.where((c) => c.answer == ChecklistAnswer.no).length;

    final roleLabel = widget.state.isGeneralManager
        ? 'General Manager'
        : widget.state.isStoreManager
            ? 'Store Manager'
            : 'Staff';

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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Create Daily Checklist',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              '$roleLabel Interface • Module B (Daily Checklist)',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Staff & Operations Metadata Card (Auto-filled per Section B)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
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
                        'Report & Assignment Details',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Module 1–7 EOD',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Report Name
                  Text(
                    'Report / Task Name',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      suffixIcon: PopupMenuButton<String>(
                        icon: const Icon(Icons.arrow_drop_down_rounded,
                            color: AppColors.primaryGreen),
                        tooltip: 'Select Predefined EOD Report',
                        onSelected: (val) {
                          setState(() {
                            _titleController.text = val;
                          });
                        },
                        itemBuilder: (ctx) => [
                          'Daily Inventory Operations Report',
                          'Daily Warehouse and Packing Operations Report',
                          'Daily Store Operations EOD Report',
                          'Daily Sales Supervisors Report',
                          'Daily CRM Report',
                          'Daily HR Reports',
                          'Daily Fresh Produce Quality Audit',
                          'Daily Chilled & Dairy Compliance Report',
                          'Daily Bakery & Food Safety Report',
                        ]
                            .map((name) => PopupMenuButtonEntry(value: name))
                            .toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Department Dropdown
                  Text(
                    'Department (Auto-filled / Selectable)',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _selectedDepartment,
                    items: DepartmentChecklistTemplates.departments
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedDepartment = val;
                          _titleController.text = DepartmentChecklistTemplates
                              .getDefaultReportNameForDepartment(val);
                        });
                        _loadCheckpointsForDepartment(val);
                      }
                    },
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      prefixIcon: const Icon(Icons.category_rounded,
                          size: 20, color: AppColors.primaryGreen),
                    ),
                  ),
                  const Divider(height: 24, color: Color(0xFFF1F5F9)),

                  // Auto-filled info rows
                  _buildMetadataRow(
                    icon: Icons.storefront_rounded,
                    label: 'Branch (Auto-filled)',
                    value: user.storeBranch.isNotEmpty
                        ? '${user.storeBranch}${user.branchId != null ? ' (Branch #${user.branchId})' : ''}'
                        : 'Kerala Branch (UT004)',
                  ),
                  const SizedBox(height: 10),
                  _buildMetadataRow(
                    icon: Icons.badge_rounded,
                    label: 'Submitter (Login ID)',
                    value: '${user.name} (${user.username}) • ${user.role}',
                  ),
                  const SizedBox(height: 10),
                  _buildMetadataRow(
                    icon: Icons.schedule_rounded,
                    label: 'Submission Timestamp (System-generated)',
                    value: submissionDateStr,
                  ),
                  const SizedBox(height: 10),

                  // Operation Date Picker (allows back-dating per spreadsheet)
                  InkWell(
                    onTap: _pickOperationDate,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              size: 18, color: AppColors.primaryGreen),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Operation Date (Allows back-dated operations)',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  operationDateStr,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    color: AppColors.textDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Change',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Predefined Department SOP Checkpoints Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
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
                        'Predefined SOP Checkpoints',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      Text(
                        '$answeredCount of ${_checkpoints.length} Answered',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: answeredCount == _checkpoints.length
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Standard operating procedures for $_selectedDepartment department. Mark Yes, No, or N/A.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (answeredCount > 0) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '$passedCount Yes',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF16A34A)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '$issuesCount No',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFDC2626)),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),

                  // Checkpoints List
                  for (int i = 0; i < _checkpoints.length; i++) ...[
                    _buildCheckpointTile(i, _checkpoints[i]),
                    if (i < _checkpoints.length - 1)
                      const Divider(height: 16, color: Color(0xFFF1F5F9)),
                  ],

                  const SizedBox(height: 14),
                  // Add Custom Checkpoint button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(
                            color: AppColors.primaryGreen, width: 1.2),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.add_task_rounded,
                          size: 18, color: AppColors.primaryGreen),
                      label: Text(
                        'Add Custom Checkpoint',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      onPressed: _showAddCustomCheckpointDialog,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Details & Discrepancies Card (Per Spreadsheet specification)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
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
                  Text(
                    'Operational Notes & Challenges',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add a short note on task, highlight challenges or discrepancies found during EOD shift.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _detailsController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText:
                          'e.g. Completed chiller temperature log. 2 damaged milk cartons returned to vendor...',
                      hintStyle: const TextStyle(fontSize: 12.5),
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4. File Upload (Multiple file upload: Image, Excel or Word)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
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
                        'Photographic Proof & Documents',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      Text(
                        '${_attachedFiles.length} file(s)',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Attach shelf pictures, Excel checklists (.xlsx), or Word records (.docx).',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.camera_alt_rounded,
                              size: 16, color: AppColors.primaryGreen),
                          label: const Text('Add Photo',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          onPressed: _attachPhoto,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.table_chart_rounded,
                              size: 16, color: Color(0xFF0284C7)),
                          label: const Text('.xlsx Excel',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          onPressed: () => _attachDocument('xlsx'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.description_rounded,
                              size: 16, color: Color(0xFFD97706)),
                          label: const Text('.docx Log',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          onPressed: () => _attachDocument('docx'),
                        ),
                      ),
                    ],
                  ),
                  if (_attachedFiles.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _attachedFiles.map((file) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                file.endsWith('.jpg')
                                    ? Icons.image_rounded
                                    : Icons.insert_drive_file_rounded,
                                size: 15,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 6),
                              Text(file,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () =>
                                    setState(() => _attachedFiles.remove(file)),
                                child: const Icon(Icons.close_rounded,
                                    size: 14, color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 5. Arrears & 11:00 PM Deadline Warning Notice Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: Color(0xFFD97706), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Daily reports expire at 11:00 PM the next day. If not submitted by then, they move to the Arrears Section (View Only). You will need Admin approval to submit any report that has moved to Arrears.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: const Color(0xFF92400E),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 6. Action Buttons (Save Draft / Submit EOD Report)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(
                          color: Color(0xFF94A3B8), width: 1.2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () => _handleSave(submitNow: false),
                    child: Text(
                      'Save as Pending',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 1,
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () => _handleSave(submitNow: true),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            'Submit EOD Checklist',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.primaryGreen),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCheckpointTile(int index, ChecklistSubItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: item.answer == ChecklistAnswer.yes
                      ? const Color(0xFFDCFCE7)
                      : (item.answer == ChecklistAnswer.no
                          ? const Color(0xFFFEE2E2)
                          : const Color(0xFFF1F5F9)),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: item.answer == ChecklistAnswer.yes
                        ? const Color(0xFF16A34A)
                        : (item.answer == ChecklistAnswer.no
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF64748B)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // 3-way toggle buttons: Yes / No / N/A
          Row(
            children: [
              _buildChoicePill(
                label: 'Yes (Pass)',
                isSelected: item.answer == ChecklistAnswer.yes,
                selectedColor: const Color(0xFF16A34A),
                selectedBg: const Color(0xFFDCFCE7),
                onTap: () {
                  setState(() {
                    item.answer = ChecklistAnswer.yes;
                    item.isCompleted = true;
                  });
                },
              ),
              const SizedBox(width: 8),
              _buildChoicePill(
                label: 'No (Issue)',
                isSelected: item.answer == ChecklistAnswer.no,
                selectedColor: const Color(0xFFDC2626),
                selectedBg: const Color(0xFFFEE2E2),
                onTap: () {
                  setState(() {
                    item.answer = ChecklistAnswer.no;
                    item.isCompleted = true;
                  });
                },
              ),
              const SizedBox(width: 8),
              _buildChoicePill(
                label: 'N/A',
                isSelected: item.answer == ChecklistAnswer.na,
                selectedColor: const Color(0xFF64748B),
                selectedBg: const Color(0xFFF1F5F9),
                onTap: () {
                  setState(() {
                    item.answer = ChecklistAnswer.na;
                    item.isCompleted = true;
                  });
                },
              ),
            ],
          ),
          // If marked No, show observation note field
          if (item.answer == ChecklistAnswer.no) ...[
            const SizedBox(height: 8),
            TextField(
              decoration: InputDecoration(
                hintText: 'Describe issue or discrepancy found...',
                hintStyle: const TextStyle(fontSize: 11.5),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onChanged: (val) => item.note = val,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChoicePill({
    required String label,
    required bool isSelected,
    required Color selectedColor,
    required Color selectedBg,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? selectedBg : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? selectedColor : const Color(0xFFE2E8F0),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? selectedColor : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }
}

class PopupMenuButtonEntry extends PopupMenuEntry<String> {
  final String value;
  const PopupMenuButtonEntry({super.key, required this.value});

  @override
  double get height => 38;

  @override
  bool represents(String? value) => this.value == value;

  @override
  State<PopupMenuButtonEntry> createState() => _PopupMenuButtonEntryState();
}

class _PopupMenuButtonEntryState extends State<PopupMenuButtonEntry> {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pop(context, widget.value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          widget.value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
