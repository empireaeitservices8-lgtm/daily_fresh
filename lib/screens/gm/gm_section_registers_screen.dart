import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/operations_model.dart';
import '../../models/register_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/notification_button.dart';
import '../notifications_screen.dart';

class GmSectionRegistersScreen extends StatefulWidget {
  final AppState state;

  const GmSectionRegistersScreen({super.key, required this.state});

  @override
  State<GmSectionRegistersScreen> createState() =>
      _GmSectionRegistersScreenState();
}

class _GmSectionRegistersScreenState extends State<GmSectionRegistersScreen> {
  String _selectedBranch = 'All';
  String _selectedRegisterType = 'All';
  final String _selectedDepartment = 'All';
  bool _isLoading = false;
  String? _errorMessage;
  List<GmRegisterSubmissionItem> _apiRegisters = [];

  @override
  void initState() {
    super.initState();
    _fetchSectionRegisters();
  }

  Future<void> _fetchSectionRegisters() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    int? branchId;
    if (_selectedBranch != 'All') {
      branchId = widget.state.resolveBranchId(_selectedBranch);
    }

    dynamic regTypeParam;
    if (_selectedRegisterType != 'All') {
      regTypeParam = _selectedRegisterType.toLowerCase();
    }

    try {
      final items = await widget.state.loadGmSectionRegisters(
        branch: branchId,
        registerType: regTypeParam,
      );
      if (mounted) {
        setState(() {
          _apiRegisters = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load section registers.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    List<GmRegisterSubmissionItem> filtered = _apiRegisters;

    if (_selectedBranch != 'All') {
      filtered = filtered
          .where((r) =>
              r.branch.toLowerCase().contains(_selectedBranch.toLowerCase()))
          .toList();
    }

    if (_selectedRegisterType != 'All') {
      filtered = filtered
          .where((r) =>
              r.registerTypeId.toLowerCase() ==
                  _selectedRegisterType.toLowerCase() ||
              r.registerTypeName
                  .toLowerCase()
                  .contains(_selectedRegisterType.toLowerCase()))
          .toList();
    }

    if (_selectedDepartment != 'All') {
      filtered = filtered
          .where((r) => r.department
              .toLowerCase()
              .contains(_selectedDepartment.toLowerCase()))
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
          'Section Registers (Module 9)',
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
                MaterialPageRoute(
                    builder: (_) => NotificationsScreen(state: widget.state)),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Filter Controls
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
                      'All 9 Operational Register Types',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      'Audit & Statutory Log',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    // Branch Dropdown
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
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 12, color: AppColors.textDark),
                            items: [
                              const DropdownMenuItem(
                                  value: 'All', child: Text('All Branches')),
                              ...widget.state.branches.map((b) => DropdownMenuItem(
                                value: b.name,
                                child: Text(b.name, overflow: TextOverflow.ellipsis),
                              )),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedBranch = val);
                                _fetchSectionRegisters();
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Register Type Dropdown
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
                            value: _selectedRegisterType,
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 12, color: AppColors.textDark),
                            items: [
                              const DropdownMenuItem(
                                  value: 'All', child: Text('All 9 Registers')),
                              ...AvailableRegisters.all
                                  .map((r) => DropdownMenuItem(
                                        value: r.id,
                                        child: Text(r.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                      )),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedRegisterType = val);
                                _fetchSectionRegisters();
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Register Submissions List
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
                              onPressed: _fetchSectionRegisters,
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
                        onRefresh: _fetchSectionRegisters,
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
                                            Icons.fact_check_outlined,
                                            size: 40,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No Section Registers',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'No statutory register submissions found for the selected criteria.',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        ElevatedButton.icon(
                                          onPressed: _fetchSectionRegisters,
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
                      final dateFormatted = DateFormat('MMM d, yyyy â€¢ hh:mm a')
                          .format(item.submissionDate);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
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
                                Expanded(
                                  child: Text(
                                    item.registerTypeName,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.status,
                                    style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF16A34A)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.branch} â€¢ ${item.department}',
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: AppColors.primaryGreen,
                                  fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Logged by ${item.submitterName} â€¢ $dateFormatted',
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.notes,
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: AppColors.textDark
                                      .withValues(alpha: 0.8)),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(Icons.attach_file_rounded,
                                    size: 16, color: AppColors.textMuted),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    item.fileNames.isNotEmpty
                                        ? item.fileNames.join(', ')
                                        : 'No attachments',
                                    style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        color: const Color(0xFF2563EB),
                                        fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    minimumSize: const Size(60, 30),
                                    side: const BorderSide(
                                        color: Color(0xFFCBD5E1)),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8)),
                                  ),
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          item.fileNames.isNotEmpty
                                              ? 'Inspecting register document: ${item.fileNames.first}'
                                              : 'No attached document returned by API.',
                                        ),
                                        backgroundColor: AppColors.primaryGreen,
                                      ),
                                    );
                                  },
                                  child: const Text('Inspect',
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700)),
                                ),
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
    );
  }
}
