import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../models/checklist_model.dart';
import '../../providers/app_state.dart';
import '../../services/offline_sync_service.dart';
import '../../theme/app_theme.dart';
import 'checklist_success_screen.dart';

class SubmitChecklistScreen extends StatefulWidget {
  final ChecklistItem item;
  final VoidCallback onSubmitted;
  final AppState? state;

  const SubmitChecklistScreen({
    super.key,
    required this.item,
    required this.onSubmitted,
    this.state,
  });

  @override
  State<SubmitChecklistScreen> createState() => _SubmitChecklistScreenState();
}

class _SubmitChecklistScreenState extends State<SubmitChecklistScreen> {
  late ChecklistItem _item;
  DateTime _operationDate = DateTime.now();
  bool _isSubmitting = false;
  final List<String> _photos = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _item = widget.item;

    final tplQuestions = widget.state?.staffChecklistTemplate?['questions'];
    if (_item.subItems.isEmpty && tplQuestions is List && tplQuestions.isNotEmpty) {
      for (final q in tplQuestions) {
        if (q is Map<String, dynamic>) {
          _item.subItems.add(ChecklistSubItem(
            id: (q['id'] ?? '').toString(),
            title: (q['question'] ?? q['title'] ?? q['text'] ?? 'SOP Check').toString(),
          ));
        }
      }
    }
  }

  void _pickOperationDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _operationDate,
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
      setState(() {
        _operationDate = picked;
      });
    }
  }

  void _submit() async {
    if (_isSubmitting) return;

    final unanswered = _item.subItems.where((s) => s.answer == null).toList();
    if (unanswered.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please answer all checklist checkpoints (${unanswered.length} remaining)'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final cleanChecklistId = _item.id
        .replaceAll('api-chk-', '')
        .replaceAll('chk-', '');
    final opDateStr = DateFormat('yyyy-MM-dd').format(_operationDate);
    final payload = <String, dynamic>{
      'instance': cleanChecklistId,
      'operation_date': opDateStr,
      'client_uuid': 'chk-${DateTime.now().millisecondsSinceEpoch}',
      'answers': _item.subItems.map((s) {
        final ans = s.answer ?? ChecklistAnswer.yes;
        final val = ans == ChecklistAnswer.yes
            ? 'yes'
            : (ans == ChecklistAnswer.no ? 'no' : 'na');
        return {
          'question': s.id,
          'value': val,
          'is_critical_fail': ans == ChecklistAnswer.no,
        };
      }).toList(),
    };

    bool apiOk = false;
    if (widget.state != null) {
      apiOk = await widget.state!.submitChecklistWithApi(
        checklistId: cleanChecklistId,
        data: payload,
      );
    }
    if (!mounted) return;

    final submitterName = widget.state?.currentUser.name ?? 'Staff';

    setState(() {
      for (final s in _item.subItems) {
        s.answer ??= ChecklistAnswer.yes;
        s.isCompleted = true;
      }
      _item.status = ChecklistStatus.completed;
      _item.submittedAt = DateTime.now();
      _item.photos = List.from(_photos);
      _isSubmitting = false;
    });

    if (!apiOk) {
      OfflineSyncService().enqueueSubmission(
        type: OfflineItemType.dailyChecklist,
        title: _item.title,
        submitter: submitterName,
        payload: {
          'checklistId': _item.id,
          'completedCount': _item.completedSubItemCount,
          'operationDate': _operationDate.toIso8601String(),
        },
      );
    }

    widget.onSubmitted();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (ctx) => ChecklistSuccessScreen(
          item: _item,
          onViewSubmitted: () {
            Navigator.pop(ctx);
          },
          onClose: () {
            Navigator.pop(ctx);
          },
        ),
      ),
    );
  }

  Future<void> _pickChecklistPhoto(ImageSource source) async {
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

  void _addPhotoOption() {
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
                _pickChecklistPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF2563EB)),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickChecklistPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final submissionDateStr = DateFormat('MMMM d, y hh:mm a').format(DateTime.now());
    final opDateStr = DateFormat('MMMM d, y').format(_operationDate);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: Colors.white,
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Submit Daily Checklist (Module B)',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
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
            // Module B Auto-filled Metadata Card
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
                    _item.title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Department: ${_item.section} • Due: ${_item.dueTime}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),

                  _buildMetaRow(
                    'Submitter Name',
                    widget.state != null
                        ? '${widget.state!.currentUser.name} (${widget.state!.currentUser.employeeId})'
                        : 'Staff Member',
                  ),
                  const SizedBox(height: 6),
                  _buildMetaRow('Submission Date', submissionDateStr, isSystem: true),
                  const SizedBox(height: 10),

                  // Operation Date Picker (Allows back-dated operation per Module B)
                  InkWell(
                    onTap: _pickOperationDate,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Operation Date (Allows Back-dating)',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                opDateStr,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                          const Icon(Icons.edit_calendar_rounded, size: 20, color: AppColors.primaryGreen),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // SOP Format Header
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
                  'Yes / No / N/A Format',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Sub-item Questionnaire with Yes, No, N/A options
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _item.subItems.length,
              itemBuilder: (context, index) {
                final sub = _item.subItems[index];

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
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
                      Text(
                        '${index + 1}. ${sub.title}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _buildRadioOption(
                            label: 'Yes',
                            value: ChecklistAnswer.yes,
                            groupValue: sub.answer,
                            activeColor: const Color(0xFF16A34A),
                            onChanged: (val) {
                              setState(() {
                                sub.answer = val;
                                sub.isCompleted = true;
                              });
                            },
                          ),
                          const SizedBox(width: 20),
                          _buildRadioOption(
                            label: 'No',
                            value: ChecklistAnswer.no,
                            groupValue: sub.answer,
                            activeColor: const Color(0xFFEF4444),
                            onChanged: (val) {
                              setState(() {
                                sub.answer = val;
                                sub.isCompleted = true;
                              });
                            },
                          ),
                          const SizedBox(width: 20),
                          _buildRadioOption(
                            label: 'N/A',
                            value: ChecklistAnswer.na,
                            groupValue: sub.answer,
                            activeColor: const Color(0xFF64748B),
                            onChanged: (val) {
                              setState(() {
                                sub.answer = val;
                                sub.isCompleted = true;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 10),

            // Add Photos Section
            Text(
              'Add Photos (Optional)',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ..._photos.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final url = entry.value;
                    return Stack(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          margin: const EdgeInsets.only(right: 10, top: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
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
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded, size: 12, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                  InkWell(
                    onTap: _addPhotoOption,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 80,
                      height: 80,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            color: AppColors.textMuted,
                            size: 24,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Add',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        'Submit Daily Report',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15.5,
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

  Widget _buildMetaRow(String label, String value, {bool isSystem = false}) {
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
            fontWeight: isSystem ? FontWeight.w700 : FontWeight.w600,
            color: isSystem ? AppColors.primaryGreen : AppColors.textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildRadioOption({
    required String label,
    required ChecklistAnswer value,
    required ChecklistAnswer? groupValue,
    required Color activeColor,
    required ValueChanged<ChecklistAnswer> onChanged,
  }) {
    final isSelected = value == groupValue;

    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? activeColor : const Color(0xFFCBD5E1),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: activeColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.textDark : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
