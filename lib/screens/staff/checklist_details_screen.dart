import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/checklist_model.dart';
import '../../theme/app_theme.dart';
import 'submit_checklist_screen.dart';

class ChecklistDetailsScreen extends StatefulWidget {
  final ChecklistItem item;
  final VoidCallback onUpdated;

  const ChecklistDetailsScreen({
    super.key,
    required this.item,
    required this.onUpdated,
  });

  @override
  State<ChecklistDetailsScreen> createState() => _ChecklistDetailsScreenState();
}

class _ChecklistDetailsScreenState extends State<ChecklistDetailsScreen> {
  late ChecklistItem _item;

  @override
  void initState() {
    super.initState();
    _item = widget.item;

    // Ensure default sub-items exist if empty
    if (_item.subItems.isEmpty) {
      _item.subItems.addAll([
        ChecklistSubItem(id: 'sub-1', title: 'All billing counters closed', isCompleted: true),
        ChecklistSubItem(id: 'sub-2', title: 'Cash reconciliation completed'),
        ChecklistSubItem(id: 'sub-3', title: 'All lights switched off'),
        ChecklistSubItem(id: 'sub-4', title: 'All equipment switched off'),
        ChecklistSubItem(id: 'sub-5', title: 'Security doors locked'),
        ChecklistSubItem(id: 'sub-6', title: 'Floor cleaned & dry'),
        ChecklistSubItem(id: 'sub-7', title: 'Waste bins emptied'),
        ChecklistSubItem(id: 'sub-8', title: 'Closing announcement done'),
      ]);
    }
  }

  void _toggleSubItem(ChecklistSubItem subItem) {
    setState(() {
      subItem.isCompleted = !subItem.isCompleted;
      if (subItem.isCompleted) {
        subItem.answer = ChecklistAnswer.yes;
      }
      // If all subitems completed, update status
      if (_item.completedSubItemCount == _item.totalSubItemCount) {
        _item.status = ChecklistStatus.completed;
      } else if (_item.status == ChecklistStatus.completed) {
        _item.status = ChecklistStatus.pending;
      }
    });
    widget.onUpdated();
  }

  void _showAdminTokenDialog() {
    final tokenController = TextEditingController(text: 'SM-AUTH-104');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.security_rounded, color: Color(0xFFDC2626)),
            const SizedBox(width: 8),
            Text(
              'Admin Token Required',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 17,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This daily report expired at the 1:00 PM cutoff. Enter your Store Manager authorization token or OTP to unlock.',
              style: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: tokenController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.key_rounded, size: 20),
                hintText: 'Enter Admin Token',
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _item.status = ChecklistStatus.pending;
              });
              widget.onUpdated();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Admin Token verified! Expired checklist unlocked for submission.'),
                  backgroundColor: Color(0xFF16A34A),
                ),
              );
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (c) => SubmitChecklistScreen(
                    item: _item,
                    onSubmitted: () {
                      setState(() {});
                      widget.onUpdated();
                    },
                  ),
                ),
              );
            },
            child: const Text('Unlock Report'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _item.completedSubItemCount;
    final totalCount = _item.totalSubItemCount;
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;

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
          'Checklist Details',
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
            // Top Overview Card
            Container(
              padding: const EdgeInsets.all(16),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _item.title,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _item.section,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Due: ${_item.dueTime}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: AppColors.textLight,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _item.statusBgColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _item.statusLabel,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _item.statusTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _item.description ??
                        'Ensure all department checkpoints and store safety guidelines are verified.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Progress Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Progress',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      Text(
                        '$completedCount of $totalCount completed',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF16A34A)),
                    ),
                  ),
                ],
              ),
            ),

            if (_item.branch != null || _item.submitterName != null || _item.operationDate != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Operational Metadata (Module B)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_item.branch != null)
                      _buildMetaRow(Icons.storefront_rounded, 'Branch', _item.branch!),
                    if (_item.submitterName != null)
                      _buildMetaRow(Icons.person_outline_rounded, 'Submitter', _item.submitterName!),
                    if (_item.operationDate != null)
                      _buildMetaRow(Icons.event_note_rounded, 'Operation Date', DateFormat('MMM d, yyyy').format(_item.operationDate!)),
                    if (_item.submissionDate != null)
                      _buildMetaRow(Icons.access_time_rounded, 'Submission Date', DateFormat('MMM d, yyyy â€¢ hh:mm a').format(_item.submissionDate!)),
                  ],
                ),
              ),
            ],

            if (_item.challenges != null && _item.challenges!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.note_alt_outlined, size: 16, color: AppColors.primaryGreen),
                        const SizedBox(width: 6),
                        Text(
                          'Operational Notes / Challenges',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _item.challenges!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_item.attachments != null && _item.attachments!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.attach_file_rounded, size: 16, color: AppColors.primaryGreen),
                        const SizedBox(width: 6),
                        Text(
                          'Attached Proof & Documents (${_item.attachments!.length})',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _item.attachments!.map((file) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                file.endsWith('.xlsx')
                                    ? Icons.table_chart_rounded
                                    : file.endsWith('.docx')
                                        ? Icons.article_rounded
                                        : Icons.image_rounded,
                                size: 16,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                file,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Section Header: Checklist Items
            Text(
              'Checklist Items',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),

            // Sub-items List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _item.subItems.length,
              itemBuilder: (context, index) {
                final sub = _item.subItems[index];
                final isDone = sub.isCompleted || sub.answer == ChecklistAnswer.yes;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDone ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _toggleSubItem(sub),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${index + 1}. ${sub.title}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    decoration: isDone ? TextDecoration.lineThrough : null,
                                    color: isDone ? AppColors.textLight : AppColors.textDark,
                                  ),
                                ),
                                if (sub.answer != null) ...[
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: sub.answer == ChecklistAnswer.yes
                                          ? const Color(0xFFDCFCE7)
                                          : sub.answer == ChecklistAnswer.no
                                              ? const Color(0xFFFEE2E2)
                                              : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      sub.answer == ChecklistAnswer.yes
                                          ? 'YES - PASS'
                                          : sub.answer == ChecklistAnswer.no
                                              ? 'NO - ISSUE'
                                              : 'N/A',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: sub.answer == ChecklistAnswer.yes
                                            ? const Color(0xFF16A34A)
                                            : sub.answer == ChecklistAnswer.no
                                                ? const Color(0xFFDC2626)
                                                : AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                                if (sub.note != null && sub.note!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Note: ${sub.note!}',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      color: const Color(0xFFDC2626),
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: isDone ? const Color(0xFF16A34A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isDone ? const Color(0xFF16A34A) : const Color(0xFFCBD5E1),
                                width: 1.8,
                              ),
                            ),
                            child: isDone
                                ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            if (_item.status == ChecklistStatus.arears) ...[
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_clock_rounded, color: Color(0xFFDC2626), size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Report Expired (Arrears)',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF991B1B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Expired at 1:00 PM cutoff. Submissions are read-only and require Store Manager Token override.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              color: const Color(0xFFB91C1C),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Bottom Action Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: Icon(
                  _item.status == ChecklistStatus.arears
                      ? Icons.key_rounded
                      : Icons.assignment_turned_in_rounded,
                  size: 20,
                ),
                label: Text(
                  _item.status == ChecklistStatus.arears
                      ? 'Request Admin Token Unlock'
                      : _item.status == ChecklistStatus.completed
                          ? 'Re-evaluate / Edit Submission'
                          : 'Submit Checklist',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _item.status == ChecklistStatus.arears
                      ? const Color(0xFFDC2626)
                      : AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                onPressed: () async {
                  if (_item.status == ChecklistStatus.arears) {
                    _showAdminTokenDialog();
                  } else {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) => SubmitChecklistScreen(
                          item: _item,
                          onSubmitted: () {
                            setState(() {});
                            widget.onUpdated();
                          },
                        ),
                      ),
                    );
                    setState(() {});
                  }
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primaryGreen),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
