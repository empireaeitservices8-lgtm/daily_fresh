import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/operations_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/notification_button.dart';
import '../notifications_screen.dart';

class GmSectionArrangementScreen extends StatefulWidget {
  final AppState state;

  const GmSectionArrangementScreen({super.key, required this.state});

  @override
  State<GmSectionArrangementScreen> createState() => _GmSectionArrangementScreenState();
}

class _GmSectionArrangementScreenState extends State<GmSectionArrangementScreen> {
  String _selectedBranch = 'All';
  String _selectedStatus = 'All';
  bool _isLoading = false;
  String? _errorMessage;
  List<GmSectionDisplayItem> _apiDisplays = [];

  @override
  void initState() {
    super.initState();
    _fetchSectionArrangements();
  }

  Future<void> _fetchSectionArrangements() async {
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
      final items = await widget.state.loadGmSectionArrangements(
        branch: branchId,
        status: statusParam,
      );
      if (mounted) {
        setState(() {
          _apiDisplays = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load section arrangements.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    List<GmSectionDisplayItem> filtered = _apiDisplays;

    if (_selectedBranch != 'All') {
      filtered = filtered
          .where((d) => d.branch.toLowerCase().contains(_selectedBranch.toLowerCase()))
          .toList();
    }

    if (_selectedStatus == 'On-Time') {
      filtered = filtered.where((d) => !d.isArrears).toList();
    } else if (_selectedStatus == 'Arrears') {
      filtered = filtered.where((d) => d.isArrears).toList();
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
          'Section Arrangement (Module 8)',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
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
      body: Column(
        children: [
          // Cutoff Banner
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
                      'Morning Arrangement Monitoring',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '10:00 AM CUTOFF RULE',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFD97706),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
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
                                _fetchSectionArrangements();
                              }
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
                                value: 'All', child: Text('All Submissions')),
                            DropdownMenuItem(
                                value: 'On-Time',
                                child: Text('On-Time (< 10 AM)')),
                            DropdownMenuItem(
                                value: 'Arrears',
                                child: Text('In Arrears (> 10 AM)')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedStatus = val);
                              _fetchSectionArrangements();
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

          // Submissions List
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
                              onPressed: _fetchSectionArrangements,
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
                        onRefresh: _fetchSectionArrangements,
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
                                            Icons.photo_library_outlined,
                                            size: 40,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No Section Arrangements',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'No morning shelf display submissions found for today (10:00 AM cutoff).',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        ElevatedButton.icon(
                                          onPressed: _fetchSectionArrangements,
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
                      final formattedTime = DateFormat('hh:mm a').format(item.submissionDate);
                      final formattedDate = DateFormat('MMM d, yyyy').format(item.submissionDate);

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
                                Text(
                                  item.department,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryGreen,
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
                                        ? (isApproved ? 'GM ARREARS APPROVED' : 'MISSED 10:00 AM CUTOFF')
                                        : 'SUBMITTED ON-TIME',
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
                            const SizedBox(height: 6),
                            Text(
                              item.sectionName,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.branch} â€¢ By ${item.submitterName}',
                              style: GoogleFonts.plusJakartaSans(fontSize: 11.5, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Timestamp: $formattedDate â€¢ $formattedTime (${item.status})',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: item.isArrears ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.notes,
                              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textDark.withValues(alpha: 0.8)),
                            ),
                            const SizedBox(height: 12),

                            // Photo preview thumbnails
                            if (item.photoUrls.isEmpty)
                              Text(
                                item.photosCount > 0
                                    ? '${item.photosCount} photo(s) recorded on server (preview URLs not attached)'
                                    : 'No photos attached.',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                  fontStyle: FontStyle.italic,
                                ),
                              )
                            else
                              Row(
                                children: [
                                  ...item.photoUrls.map((url) {
                                    return GestureDetector(
                                      onTap: () => _showPhotoViewer(context, url, item.sectionName),
                                      child: Container(
                                        margin: const EdgeInsets.only(right: 8),
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: const Color(0xFFCBD5E1)),
                                          image: DecorationImage(image: NetworkImage(url), fit: BoxFit.cover),
                                        ),
                                      ),
                                    );
                                  }),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                    icon: const Icon(Icons.photo_library_outlined, size: 15, color: AppColors.primaryGreen),
                                    label: Text(
                                      'Inspect Photos (${item.photoUrls.length})',
                                      style: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primaryGreen),
                                    ),
                                    onPressed: () {
                                      if (item.photoUrls.isNotEmpty) {
                                        _showPhotoViewer(context, item.photoUrls.first, item.sectionName);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            if (item.isArrears && !isApproved) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 42,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF16A34A),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  icon: const Icon(Icons.verified_rounded, size: 18),
                                  label: const Text('GM Approve Arrears Exception', style: TextStyle(fontWeight: FontWeight.w700)),
                                  onPressed: () {
                                    widget.state.approveArrearsReport(item.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('GM approved arrears for ${item.sectionName}'),
                                        backgroundColor: const Color(0xFF16A34A),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
          ),
        ],
      ),
    );
  }

  void _showPhotoViewer(BuildContext context, String url, String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColors.primaryGreen,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Image.network(
              url,
              fit: BoxFit.contain,
              height: 320,
              errorBuilder: (_, __, ___) => const SizedBox(
                height: 200,
                child: Center(child: Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Section Arrangement Photograph verification recorded under 10:00 AM cutoff standard.',
                style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

