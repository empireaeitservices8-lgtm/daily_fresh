import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/task_success_dialog.dart';

class SubmitTaskScreen extends StatefulWidget {
  final TaskItem task;
  final AppState state;

  const SubmitTaskScreen({
    super.key,
    required this.task,
    required this.state,
  });

  @override
  State<SubmitTaskScreen> createState() => _SubmitTaskScreenState();
}

class _SubmitTaskScreenState extends State<SubmitTaskScreen> {
  late TaskItem _selectedTask;
  late TextEditingController _skuCountController;
  late TextEditingController _discrepancyDetailsController;
  late TextEditingController _actionsTakenController;
  late TextEditingController _notesController;
  String _discrepancyValue = 'No';
  bool _isSubmitting = false;
  late List<String> _photos;
  final List<String> _attachedDocuments = [];
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _selectedTask = widget.task;
    _skuCountController = TextEditingController(
      text: _selectedTask.skuCount != null ? '${_selectedTask.skuCount}' : '',
    );
    _discrepancyValue = (_selectedTask.discrepancyFound == true) ? 'Yes' : 'No';
    _discrepancyDetailsController = TextEditingController(
      text: _selectedTask.discrepancyDetails ?? '',
    );
    _actionsTakenController = TextEditingController(
      text: _selectedTask.actionsTaken ?? '',
    );
    _notesController = TextEditingController(
      text: '',
    );
    _photos = List<String>.from(_selectedTask.photoUrls);
    if (_selectedTask.attachedFiles.isNotEmpty) {
      _attachedDocuments.addAll(_selectedTask.attachedFiles);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _prefillServerSubmission();
      }
    });
  }

  Future<void> _prefillServerSubmission() async {
    final existing =
        await widget.state.loadStaffTaskSubmissionDetail(_selectedTask.id);
    if (!mounted || existing == null) return;
    final sub = existing['submission'] is Map<String, dynamic>
        ? existing['submission'] as Map<String, dynamic>
        : existing;
    final sku = sub['sku_count_checked'] ?? sub['sku_count'];
    final notes = sub['challenges_notes']?.toString() ?? '';
    final actions = sub['actions_taken']?.toString() ?? '';
    setState(() {
      if (sku != null && _skuCountController.text.isEmpty) {
        _skuCountController.text = sku.toString();
      }
      if (sub['discrepancy_found'] != null) {
        _discrepancyValue = (sub['discrepancy_found'] == true) ? 'Yes' : 'No';
      }
      if (notes.isNotEmpty && _discrepancyDetailsController.text.isEmpty) {
        _discrepancyDetailsController.text = notes;
      }
      if (actions.isNotEmpty && _actionsTakenController.text.isEmpty) {
        _actionsTakenController.text = actions;
      }
    });
  }

  void _onSelectPendingTask(TaskItem task) {
    setState(() {
      _selectedTask = task;
      _skuCountController.text = task.skuCount != null ? '${task.skuCount}' : '';
      _discrepancyValue = (task.discrepancyFound == true) ? 'Yes' : 'No';
      _discrepancyDetailsController.text = task.discrepancyDetails ?? '';
      _actionsTakenController.text = task.actionsTaken ?? '';
      _photos = List<String>.from(task.photoUrls);
      _attachedDocuments
        ..clear()
        ..addAll(task.attachedFiles);
    });
  }

  @override
  void dispose() {
    _skuCountController.dispose();
    _discrepancyDetailsController.dispose();
    _actionsTakenController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );
      if (photo != null) {
        setState(() {
          _photos.add(photo.path);
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                source == ImageSource.camera
                    ? 'Photo captured successfully!'
                    : 'Photo attached successfully!',
              ),
              backgroundColor: AppColors.primaryGreen,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        final isMissingPlugin = e.toString().contains('MissingPluginException');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isMissingPlugin
                  ? 'Camera requires a full app restart. Please stop the app and run flutter run again.'
                  : 'Could not access camera/gallery: $e',
            ),
            backgroundColor: const Color(0xFFDC2626),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _pickDocument({List<String>? extensions, String? typeLabel}) async {
    try {
      final files = await FilePicker.pickFiles(
        type: extensions != null ? FileType.custom : FileType.any,
        allowedExtensions: extensions,
      );
      if (files.isNotEmpty && mounted) {
        final fileName = files.first.name;
        setState(() {
          _attachedDocuments.add(fileName);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Attached ${typeLabel ?? "document"}: $fileName'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final isMissingPlugin = e.toString().contains('MissingPluginException');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isMissingPlugin
                  ? 'File picker requires a full app restart. Please run flutter run again.'
                  : 'Could not access file: $e',
            ),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  void _addFileModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Upload Task File (Image, Excel, Word)',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primaryGreen),
                title: const Text('Capture Image'),
                subtitle: const Text(
                  'Take a photo using device camera',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF2563EB)),
                title: const Text('Choose from Gallery'),
                subtitle: const Text(
                  'Select an existing photo from device',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.table_chart_rounded, color: Color(0xFF16A34A)),
                title: const Text('Attach Excel Spreadsheet (.xlsx)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickDocument(extensions: ['xlsx', 'xls', 'csv'], typeLabel: 'Excel spreadsheet');
                },
              ),
              ListTile(
                leading: const Icon(Icons.description_rounded, color: Color(0xFF0284C7)),
                title: const Text('Attach Word Document (.docx)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickDocument(extensions: ['docx', 'doc', 'pdf'], typeLabel: 'Word document');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() async {
    if (_isSubmitting) return;

    final rawSku = _skuCountController.text.trim();
    final sku = rawSku.isEmpty ? 0 : int.tryParse(rawSku);
    if (sku == null || sku < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid positive SKU count')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    final isDiscrepancy = _discrepancyValue == 'Yes';
    _selectedTask.submitterName = widget.state.currentUser.name;

    final String challengesNotes = _discrepancyDetailsController.text.trim();
    final String actionsTaken = _actionsTakenController.text.trim().isNotEmpty
        ? _actionsTakenController.text.trim()
        : (challengesNotes.isNotEmpty
            ? challengesNotes
            : 'Task completed successfully. All items organized and labeled.');

    final List<String> submitFiles = [
      ..._photos,
      ..._attachedDocuments,
    ];

    await widget.state.submitTask(
      taskId: _selectedTask.id,
      skuCount: sku,
      skuCountChecked: sku,
      discrepancyFound: isDiscrepancy,
      discrepancyDetails: challengesNotes,
      challengesNotes: challengesNotes,
      actionsTaken: actionsTaken,
      details: actionsTaken,
      photos: List<String>.from(_photos),
      files: submitFiles,
    );

    _selectedTask.attachedFiles = List.from(_attachedDocuments);

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    // Show success dialog
    TaskSuccessDialog.show(
      context: context,
      task: _selectedTask,
      state: widget.state,
      submissionTime: DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final formattedTime = DateFormat('MMMM d, y hh:mm a').format(now);
    final createdDateStr =
        DateFormat('MMMM d, y hh:mm a').format(_selectedTask.createdDate.toLocal());
    final localTarget = _selectedTask.targetExecutionDate.toLocal();
    final targetDateStr = (localTarget.hour == 0 && localTarget.minute == 0)
        ? DateFormat('MMMM d, y').format(localTarget)
        : DateFormat('MMMM d, y hh:mm a').format(localTarget);

    final user = widget.state.currentUser;
    final autoBranch = user.storeBranch.trim().isNotEmpty
        ? user.storeBranch
        : _selectedTask.branch;
    final autoDepartment = user.department.trim().isNotEmpty
        ? user.department
        : _selectedTask.department;
    final autoSubmitter = user.employeeId.trim().isNotEmpty
        ? '${user.name} (${user.employeeId})'
        : user.name;

    // Active pending tasks list for task switcher dropdown
    final pendingPool = widget.state.allTasks
        .where((t) =>
            t.status == TaskStatus.pending ||
            t.status == TaskStatus.inProgress ||
            t.status == TaskStatus.overdue)
        .toList();
    if (!pendingPool.any((t) => t.id == _selectedTask.id)) {
      pendingPool.insert(0, _selectedTask);
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Submit Task (Module A)',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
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
            // Active Pending Task Selector (when multiple pending tasks exist)
            if (pendingPool.length > 1) ...[
              _buildFieldLabel('Select Active Pending Task'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedTask.id,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                    items: pendingPool.map((t) {
                      return DropdownMenuItem<String>(
                        value: t.id,
                        child: Text(
                          t.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (selectedId) {
                      if (selectedId == null) return;
                      final picked = pendingPool.firstWhere(
                        (t) => t.id == selectedId,
                        orElse: () => _selectedTask,
                      );
                      _onSelectPendingTask(picked);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Workflow Auto-filled Summary Card
            Container(
              padding: const EdgeInsets.all(16),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _selectedTask.title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Status: Completed',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF16A34A),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _selectedTask.description,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),

                  // Auto-filled Metadata Grid (Card 1 Form Submission Fields)
                  _buildMetaRow('Branch', autoBranch),
                  const SizedBox(height: 6),
                  _buildMetaRow('Department', autoDepartment),
                  const SizedBox(height: 6),
                  _buildMetaRow('Submitter Name', autoSubmitter),
                  const SizedBox(height: 6),
                  _buildMetaRow('Task Created Date', createdDateStr),
                  const SizedBox(height: 6),
                  _buildMetaRow('Target Execution Date', targetDateStr),
                  const SizedBox(height: 6),
                  _buildMetaRow('Submission Date (Auto)', formattedTime, isHighlight: true),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Form Inputs Section
            Text(
              'Audit Details & Discrepancies',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 10),

            // SKU Count
            _buildFieldLabel('SKU Count Checked'),
            TextField(
              controller: _skuCountController,
              keyboardType: TextInputType.number,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
              decoration: InputDecoration(
                hintText: 'e.g. 250',
                hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.textLight),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Discrepancy Found Radio
            _buildFieldLabel('Discrepancy Found?'),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _discrepancyValue = 'Yes'),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _discrepancyValue == 'Yes' ? const Color(0xFFFEE2E2) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _discrepancyValue == 'Yes' ? const Color(0xFFDC2626) : const Color(0xFFE2E8F0),
                            width: _discrepancyValue == 'Yes' ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 16,
                              color: _discrepancyValue == 'Yes' ? const Color(0xFFDC2626) : AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Yes (Flag Issue)',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _discrepancyValue == 'Yes' ? const Color(0xFFDC2626) : AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _discrepancyValue = 'No'),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _discrepancyValue == 'No' ? const Color(0xFFDCFCE7) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _discrepancyValue == 'No' ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
                            width: _discrepancyValue == 'No' ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 16,
                              color: _discrepancyValue == 'No' ? const Color(0xFF16A34A) : AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'No (All Normal)',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _discrepancyValue == 'No' ? const Color(0xFF16A34A) : AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Discrepancy Notes / Details (Module A Field: Short note on task, highlight challenges)
            _buildFieldLabel('Challenges / Discrepancy Notes'),
            TextField(
              controller: _discrepancyDetailsController,
              maxLines: 3,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textDark,
              ),
              decoration: InputDecoration(
                hintText: 'Add a short note on task, highlight challenges or discrepancies...',
                hintStyle: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: AppColors.textLight),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Actions Taken
            _buildFieldLabel('Actions Taken'),
            TextField(
              controller: _actionsTakenController,
              maxLines: 3,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textDark,
              ),
              decoration: InputDecoration(
                hintText: 'e.g. Corrected quantities, adjusted planogram, or informed store team...',
                hintStyle: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: AppColors.textLight),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // File Upload Section (Image, Excel, Word)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Uploaded Files (Image, Excel, Word)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.attach_file_rounded, size: 16),
                  label: const Text('Add File'),
                  onPressed: _addFileModal,
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Image & File Attachments
            if (_photos.isEmpty && _attachedDocuments.isEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.attach_file_rounded, size: 18, color: AppColors.textLight),
                    const SizedBox(width: 8),
                    Text(
                      'No files attached yet. Tap "Add File" to upload proof.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Image Thumbnails with delete option
              if (_photos.isNotEmpty)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _photos.asMap().entries.map((entry) {
                      final index = entry.key;
                      final url = entry.value;
                      return Stack(
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            margin: const EdgeInsets.only(right: 10, top: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                              image: DecorationImage(
                                image: (url.startsWith('http://') || url.startsWith('https://'))
                                    ? NetworkImage(url) as ImageProvider
                                    : FileImage(File(url)),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            right: 6,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _photos.removeAt(index);
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEF4444),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close_rounded, size: 12, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              if (_photos.isNotEmpty && _attachedDocuments.isNotEmpty)
                const SizedBox(height: 10),

              // Attached Documents (Excel & Word) with delete option
              ..._attachedDocuments.map((doc) {
                final isExcel = doc.endsWith('.xlsx') || doc.endsWith('.xls');
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isExcel ? const Color(0xFFF0FDF4) : const Color(0xFFF0F9FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isExcel ? const Color(0xFFBBF7D0) : const Color(0xFFBAE6FD),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isExcel ? Icons.table_chart_rounded : Icons.description_rounded,
                        color: isExcel ? const Color(0xFF16A34A) : const Color(0xFF0284C7),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          doc,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 18),
                        tooltip: 'Remove attachment',
                        onPressed: () {
                          setState(() {
                            _attachedDocuments.remove(doc);
                          });
                        },
                      ),
                    ],
                  ),
                );
              }),
            ],
            const SizedBox(height: 24),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        'Submit Task',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF334155),
        ),
      ),
    );
  }

  Widget _buildMetaRow(String label, String value, {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w600,
            color: isHighlight ? AppColors.primaryGreen : AppColors.textDark,
          ),
        ),
      ],
    );
  }
}
