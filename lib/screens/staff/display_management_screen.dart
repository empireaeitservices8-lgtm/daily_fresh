import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../models/register_model.dart';
import '../../providers/app_state.dart';
import '../../services/offline_sync_service.dart';
import '../../theme/app_theme.dart';

class DisplayManagementScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final AppState? state;

  const DisplayManagementScreen({super.key, this.onBack, this.state});

  @override
  State<DisplayManagementScreen> createState() => _DisplayManagementScreenState();
}

class _DisplayManagementScreenState extends State<DisplayManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<String> _salesDepartments = [
    'Fresh Produce',
    'Dairy & Chilled Foods',
    'Meat & Butchery',
    'Fresh Bakery',
    'Dry Grocery & Beverages',
    'Household & Personal Care',
  ];

  final Set<String> _selectedDepartments = {'Fresh Produce'};
  bool _isUploading = false;
  final TextEditingController _notesController = TextEditingController();

  final List<String> _photos = [];
  final List<String> _attachedDocs = [];
  final ImagePicker _picker = ImagePicker();

  final List<DisplayManagementUpdate> _history = [];

  final List<DisplayManagementUpdate> _arearsList = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncFromApi();
      }
    });
  }

  Future<void> _syncFromApi() async {
    final state = widget.state;
    if (state == null) return;
    await Future.wait([
      state.loadSectionArrangementsWithApi(),
      state.loadStaffArrearsReport(),
    ]);
    if (!mounted) return;
    final loaded = state.staffSectionArrangements.map((raw) {
      final depts = raw['departments'] is List
          ? (raw['departments'] as List).join(', ')
          : (raw['department_name']?.toString() ??
              raw['department']?.toString() ??
              state.currentUser.department);
      final dt = DateTime.tryParse(
            raw['submitted_at']?.toString() ??
                raw['created_at']?.toString() ??
                raw['date']?.toString() ??
                '',
          )?.toLocal() ??
          DateTime.now();
      final imgs = raw['images'] is List
          ? (raw['images'] as List).map((e) => e.toString()).toList()
          : const <String>[];
      return DisplayManagementUpdate(
        id: raw['id']?.toString() ?? 'arr',
        department: depts,
        submissionDate: dt,
        submitterName:
            raw['submitter_name']?.toString() ?? state.currentUser.name,
        isArears: raw['is_arrears'] == true || raw['status'] == 'arrears',
        notes: raw['notes']?.toString() ?? 'Section arrangement submitted via API.',
        fileUrls: imgs,
      );
    }).toList();
    if (loaded.isNotEmpty) {
      setState(() {
        _history
          ..clear()
          ..addAll(loaded.where((e) => !e.isArears));
        _arearsList
          ..clear()
          ..addAll(loaded.where((e) => e.isArears));
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_isUploading) return;

    if (_selectedDepartments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one department/section')),
      );
      return;
    }

    if (_photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please attach at least one section arrangement photo')),
      );
      return;
    }

    setState(() {
      _isUploading = true;
    });

    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month, now.day, 10, 0);
    final bool isArears = now.isAfter(cutoff);

    final submitter = widget.state?.currentUser.name ?? 'Staff';
    final deptSummary = _selectedDepartments.join(', ');

    bool apiOk = false;
    if (widget.state != null) {
      apiOk = await widget.state!.submitDisplayArrangementWithApi(
        departments: _selectedDepartments.toList(),
        imagePaths: [..._photos, ..._attachedDocs],
        date: DateFormat('yyyy-MM-dd').format(now),
      );
    }
    if (!mounted) return;

    final newSubmission = DisplayManagementUpdate(
      id: 'disp-${now.millisecondsSinceEpoch}',
      department: deptSummary,
      submissionDate: now,
      submitterName: submitter,
      isArears: isArears,
      notes: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : (isArears
              ? 'Submitted after 10:00 AM cutoff. Moved to Arrears.'
              : 'FEFO display photo uploaded on-time before 10:00 AM deadline.'),
      fileUrls: List.from(_photos),
      fileNames: List.from(_attachedDocs),
    );

    widget.state?.markSectionArrangementSubmitted();
    if (!apiOk) {
      widget.state?.offlineService.enqueueSubmission(
        type: OfflineItemType.sectionArrangement,
        title: 'Section Display: $deptSummary',
        submitter: submitter,
        payload: {
          'departments': _selectedDepartments.toList(),
          'fileCount': _photos.length + _attachedDocs.length,
          'isArears': isArears,
          'submissionTime': now.toIso8601String(),
        },
      );
    }

    setState(() {
      if (isArears) {
        _arearsList.insert(0, newSubmission);
      } else {
        _history.insert(0, newSubmission);
      }
      _notesController.clear();
      _isUploading = false;
    });

    if (isArears) {
      _tabController.animateTo(1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('10:00 AM cutoff passed: Display update moved to Arrears (Requires Admin Approval)'),
          backgroundColor: Color(0xFFDC2626),
          duration: Duration(seconds: 4),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Display & FEFO photos submitted successfully (Before 10:00 AM)'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    }
  }

  Future<void> _pickDisplayPhoto(ImageSource source) async {
    try {
      final photo = await _picker.pickImage(source: source, imageQuality: 85);
      if (photo != null && mounted) {
        setState(() => _photos.add(photo.path));
      }
    } catch (e) {
      if (mounted) {
        final isMissingPlugin = e.toString().contains('MissingPluginException');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isMissingPlugin
                  ? 'Camera requires a full app restart. Please stop the app and run flutter run again.'
                  : 'Could not access image: $e',
            ),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  Future<void> _pickSheet() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls', 'csv', 'docx', 'pdf'],
      );
      if (files.isNotEmpty && mounted) {
        final fileName = files.first.name;
        setState(() {
          _attachedDocs.add(fileName);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Attached sheet: $fileName'),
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
                  ? 'File picker requires a full app restart (flutter run).'
                  : 'Could not attach sheet: $e',
            ),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  void _requestAdminApproval(DisplayManagementUpdate item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Request Admin Approval',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'This display update for ${item.department} is in Arears. Would you like to send an approval request to Store Admin to unlock submission?',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
            onPressed: () {
              setState(() {
                item.adminApprovalRequested = true;
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Admin approval requested. Awaiting Store Manager sign-off.'),
                  backgroundColor: Color(0xFF0284C7),
                ),
              );
            },
            child: const Text('Send Request', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final cutoffTime = DateTime(now.year, now.month, now.day, 10, 0);
    final isAfterCutoff = now.isAfter(cutoffTime);
    final dateStr = DateFormat('MMMM d, y').format(now);
    final deadlineStr = '$dateStr 10:00 AM';

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          'Daily Display Management (Module 8)',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
          labelStyle: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700),
          tabs: [
            Tab(text: 'Daily Submission (${_history.length})'),
            Tab(text: 'Daily Updates Arears (${_arearsList.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // -----------------------------------------------------------------
          // Tab 1: Daily Submission
          // -----------------------------------------------------------------
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Everyday 10:00 AM Cutoff Rule Alert Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isAfterCutoff ? const Color(0xFFFEF2F2) : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isAfterCutoff ? const Color(0xFFFECACA) : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isAfterCutoff ? Icons.warning_amber_rounded : Icons.alarm_on_rounded,
                        color: isAfterCutoff ? const Color(0xFFDC2626) : const Color(0xFFB45309),
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAfterCutoff
                                  ? 'Daily 10:00 AM Cutoff Elapsed (Arrears Active)'
                                  : 'Strict Everyday 10:00 AM Cutoff Rule',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isAfterCutoff ? const Color(0xFF991B1B) : const Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isAfterCutoff
                                  ? 'Displays must be uploaded by 10:00 AM everyday. The 10:00 AM deadline has passed, so this task will move to Arrears and require Admin approval.'
                                  : 'Must take photos of your displays and FEFO arrangements and upload them by 10:00 AM everyday. After 10:00 AM, the task moves to Arrears and requires Admin approval.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                color: isAfterCutoff ? const Color(0xFF7F1D1D) : const Color(0xFF78350F),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Form Container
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
                      Text(
                        'Upload Display & FEFO Photos',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Submission Date (Everyday 10:00 AM Cutoff & Current Status)
                      _buildFieldLabel('Submission Date (Non-editable)'),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isAfterCutoff ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isAfterCutoff ? const Color(0xFFFCA5A5) : const Color(0xFFCBD5E1),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: isAfterCutoff ? const Color(0xFFDC2626) : AppColors.primaryGreen,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  deadlineStr,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isAfterCutoff ? const Color(0xFF991B1B) : AppColors.primaryGreen,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isAfterCutoff ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isAfterCutoff ? const Color(0xFFF87171) : const Color(0xFF86EFAC),
                                ),
                              ),
                              child: Text(
                                isAfterCutoff ? 'Arrears' : 'On-Time',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isAfterCutoff ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isAfterCutoff) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFFDC2626)),
                            const SizedBox(width: 4),
                            Text(
                              'Cutoff 10:00 AM elapsed. Submission moves to Arrears.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFFDC2626),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),

                      // Sales Department Multi-Select Chips
                      _buildFieldLabel('Department / Section (Select one or more)'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _salesDepartments.map((dept) {
                          final isSelected = _selectedDepartments.contains(dept);
                          return FilterChip(
                            label: Text(
                              dept,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? Colors.white : AppColors.textDark,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.primaryGreen,
                            backgroundColor: Colors.white,
                            checkmarkColor: Colors.white,
                            side: BorderSide(
                              color: isSelected ? AppColors.primaryGreen : const Color(0xFFCBD5E1),
                            ),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedDepartments.add(dept);
                                } else {
                                  if (_selectedDepartments.length > 1) {
                                    _selectedDepartments.remove(dept);
                                  }
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Submitter Name (Auto-filled from auth)
                      _buildFieldLabel('Submitter Name'),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Text(
                          '${widget.state?.currentUser.name ?? 'Staff'} (${widget.state?.currentUser.role ?? 'Staff'})',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Notes / Observation
                      _buildFieldLabel('Arrangement & FEFO Notes'),
                      TextField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: 'e.g. End-caps aligned, expiry dates rotated properly...',
                          hintStyle: GoogleFonts.plusJakartaSans(fontSize: 12.5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Multiple File Upload Options (Image, Excel, Word)
                      _buildFieldLabel('Display Photos & Files (Image, Excel, Word)'),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            icon: const Icon(Icons.add_a_photo_outlined, size: 16),
                            label: const Text('Add Photo'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryGreen,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            onPressed: () {
                              showModalBottomSheet(
                                context: context,
                                backgroundColor: Colors.white,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                                ),
                                builder: (ctx) => SafeArea(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ListTile(
                                        leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primaryGreen),
                                        title: const Text('Capture with Camera'),
                                        onTap: () {
                                          Navigator.pop(ctx);
                                          _pickDisplayPhoto(ImageSource.camera);
                                        },
                                      ),
                                      ListTile(
                                        leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF2563EB)),
                                        title: const Text('Choose from Gallery'),
                                        onTap: () {
                                          Navigator.pop(ctx);
                                          _pickDisplayPhoto(ImageSource.gallery);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.table_chart_rounded, size: 16),
                            label: const Text('Attach Sheet'),
                            onPressed: _pickSheet,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Preview Photos with Remove Buttons
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _photos.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final url = entry.value;
                            return Stack(
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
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
                                        _photos.removeAt(idx);
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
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
                      const SizedBox(height: 8),

                      // Preview Files with Delete
                      ..._attachedDocs.map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.insert_drive_file_rounded, size: 16, color: AppColors.primaryGreen),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(f, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.red),
                                tooltip: 'Remove file',
                                onPressed: () {
                                  setState(() {
                                    _attachedDocs.remove(f);
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Submit Button with Loading State
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isAfterCutoff ? const Color(0xFFDC2626) : AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _isUploading ? null : _submit,
                          child: _isUploading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : Text(
                                  isAfterCutoff
                                      ? 'Submit to Arrears (Past 10:00 AM)'
                                      : 'Submit Display Photos (Before 10:00 AM)',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Recent Submissions Log
                Text(
                  'Today\'s Submissions Log',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),

                ..._history.map((h) => _buildHistoryCard(h)),
              ],
            ),
          ),

          // -----------------------------------------------------------------
          // Tab 2: Daily Updates Arears
          // -----------------------------------------------------------------
          ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _arearsList.length,
            itemBuilder: (context, index) {
              final ar = _arearsList[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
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
                        Text(
                          ar.department,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF991B1B),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Arears (Missed 10 AM)',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ar.notes ?? 'No display photos recorded for this department.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Status: Requires Approval',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFDC2626),
                          ),
                        ),
                        ElevatedButton.icon(
                          icon: Icon(
                            ar.adminApprovalRequested ? Icons.hourglass_top_rounded : Icons.lock_open_rounded,
                            size: 14,
                          ),
                          label: Text(
                            ar.adminApprovalRequested ? 'Approval Pending' : 'Request Admin Approval',
                            style: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ar.adminApprovalRequested ? const Color(0xFF94A3B8) : const Color(0xFFEF4444),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                          onPressed: ar.adminApprovalRequested ? null : () => _requestAdminApproval(ar),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
      ),
    );
  }

  Widget _buildHistoryCard(DisplayManagementUpdate h) {
    final timeStr = DateFormat('hh:mm a').format(h.submissionDate);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      h.department,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      timeStr,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppColors.textLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  h.notes ?? '',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
