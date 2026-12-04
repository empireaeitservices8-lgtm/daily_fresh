import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:local_auth/local_auth.dart';
import '../providers/app_state.dart';
import '../services/offline_sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/dayfresh_logo.dart';
import 'staff/arears_report_screen.dart';
import 'staff/display_management_screen.dart';
import 'staff/registers_screen.dart';
import 'store_manager/reports_hub_screen.dart';

class MoreScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenDrawer;

  const MoreScreen({
    super.key,
    required this.state,
    required this.onOpenDrawer,
  });

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isSyncing = false;
  bool _isLoadingProfile = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchLiveProfile();
      }
    });
  }

  Future<void> _fetchLiveProfile() async {
    if (!widget.state.isAuthenticated) return;
    setState(() => _isLoadingProfile = true);
    await Future.wait([
      widget.state.loadUserProfileFromApi(),
      widget.state.loadBiometricStatus(),
    ]);
    if (mounted) {
      setState(() => _isLoadingProfile = false);
    }
  }

  Future<void> _handleBiometricToggle(bool enable) async {
    if (widget.state.isUpdatingBiometric) return;

    if (enable) {
      try {
        final canBio = await _localAuth.canCheckBiometrics ||
            await _localAuth.isDeviceSupported();
        if (!canBio) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Biometric hardware is not enrolled or supported on this device.'),
              backgroundColor: Color(0xFFD97706),
            ),
          );
          return;
        }
        final verified = await _localAuth.authenticate(
          localizedReason:
              'Verify your fingerprint to enable Biometric Login on this device',
          biometricOnly: false,
        );
        if (!verified) return;
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Biometric verification failed: $e'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
        return;
      }

      final ok = await widget.state.enableBiometricWithApi();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Biometric fingerprint login enabled for this device.'
                : 'Failed to register biometric key with server.',
          ),
          backgroundColor:
              ok ? AppColors.primaryGreen : const Color(0xFFDC2626),
        ),
      );
    } else {
      final ok = await widget.state.disableBiometricWithApi();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Biometric fingerprint login disabled.'
                : 'Could not disable biometric login on server.',
          ),
          backgroundColor: ok ? AppColors.textDark : const Color(0xFFDC2626),
        ),
      );
    }
  }

  Future<void> _handleManualSync() async {
    setState(() => _isSyncing = true);
    await widget.state.offlineService.syncPendingItems();
    if (mounted) {
      setState(() => _isSyncing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.state.offlineService.isOnline
                ? 'All pending operational submissions synchronized with server.'
                : 'Device is offline. Connect to internet to sync.',
          ),
          backgroundColor: widget.state.offlineService.isOnline
              ? AppColors.primaryGreen
              : AppColors.priorityHighText,
        ),
      );
    }
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Log Out',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: AppColors.textDark,
          ),
        ),
        content: Text(
          'Are you sure you want to log out of StoreAutoPilot? Any unsynced offline submissions will be preserved on this device.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            color: AppColors.textMuted,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.state.logout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.priorityHighText,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Log Out',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final user = widget.state.currentUser;
        final offlineService = widget.state.offlineService;

        return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Navigator.canPop(context)
                ? Icons.arrow_back_rounded
                : Icons.menu_rounded,
            color: Colors.white,
            size: 26,
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              widget.onOpenDrawer();
            }
          },
        ),
        title: Text(
          widget.state.isGeneralManager
              ? 'GM Profile & Scope'
              : (widget.state.isStoreManager
                  ? 'Store Manager Profile'
                  : 'Staff Profile & Settings'),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // User Profile Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor:
                            AppColors.primaryGreen.withValues(alpha: 0.12),
                        child: Text(
                          user.initials,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    user.name,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ),
                                if (_isLoadingProfile)
                                  const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primaryGreen),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.role,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.statusCompletedBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${user.employeeId} • Active Shift',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.statusCompletedText,
                                    ),
                                  ),
                                ),
                                if (user.username.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '@${user.username}',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_rounded,
                            size: 16, color: AppColors.primaryGreen),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Authenticated via /auth/me • Privileges loaded live from backend.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Store & Department Information Card
            Container(
              padding: const EdgeInsets.all(16),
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
                        'Operational Assignment Details',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded,
                            size: 18, color: AppColors.primaryGreen),
                        tooltip: 'Refresh /auth/me profile',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: _fetchLiveProfile,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildBranchInfoItem(
                    Icons.badge_rounded,
                    'Employee ID',
                    '${user.employeeId}${user.id != null ? ' (Database ID: ${user.id})' : ''}',
                  ),
                  _buildBranchInfoItem(
                    Icons.person_outline_rounded,
                    'Username',
                    user.username,
                  ),
                  _buildBranchInfoItem(
                    Icons.email_outlined,
                    'Email Address',
                    user.email.isNotEmpty ? user.email : 'aslam@gmail.com',
                  ),
                  _buildBranchInfoItem(
                    Icons.phone_android_rounded,
                    'Registered Contact',
                    user.phone.isNotEmpty ? user.phone : '7363556353',
                  ),
                  _buildBranchInfoItem(
                    Icons.storefront_rounded,
                    widget.state.isGeneralManager
                        ? 'Operational Scope'
                        : 'Store Branch',
                    widget.state.isGeneralManager
                        ? 'Regional HQ (4 Regional Branches)'
                        : '${user.storeBranch}${user.branchId != null ? ' (Branch #${user.branchId})' : ''}',
                  ),
                  _buildBranchInfoItem(
                    Icons.corporate_fare_rounded,
                    'Department',
                    '${user.department}${user.departmentId != null ? ' (Dept #${user.departmentId})' : ''}',
                  ),
                  _buildBranchInfoItem(
                    Icons.admin_panel_settings_rounded,
                    'System Role',
                    user.role,
                  ),
                  if (widget.state.isGeneralManager)
                    _buildBranchInfoItem(
                      Icons.hub_rounded,
                      'Assigned Scope',
                      widget.state.branches.isNotEmpty
                          ? widget.state.branches.map((b) => b.name).join(', ')
                          : (user.storeBranch.isNotEmpty
                              ? user.storeBranch
                              : 'All Branches'),
                    )
                  else
                    _buildBranchInfoItem(
                      Icons.schedule_rounded,
                      'Role & Department',
                      '${user.role} • ${user.department}',
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Offline Support & Synchronization Card
            Container(
              padding: const EdgeInsets.all(16),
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
                      Row(
                        children: [
                          Icon(
                            offlineService.isOnline
                                ? Icons.wifi_rounded
                                : Icons.wifi_off_rounded,
                            color: offlineService.isOnline
                                ? AppColors.primaryGreen
                                : AppColors.priorityHighText,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Offline Support & Sync',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            offlineService.toggleOnline();
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: offlineService.isOnline
                                ? AppColors.statusCompletedBg
                                : AppColors.priorityHighBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            offlineService.isOnline
                                ? 'Online (Tap to toggle)'
                                : 'Offline Mode',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: offlineService.isOnline
                                  ? AppColors.statusCompletedText
                                  : AppColors.priorityHighText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSyncStatBox(
                          label: 'Pending Sync',
                          count: offlineService.pendingCount,
                          color: AppColors.priorityMedText,
                          bgColor: AppColors.priorityMedBg,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSyncStatBox(
                          label: 'Synced Items',
                          count: offlineService.queue
                              .where((i) =>
                                  i.status == SubmissionSyncStatus.synced)
                              .length,
                          color: AppColors.primaryGreen,
                          bgColor: AppColors.statusCompletedBg,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSyncStatBox(
                          label: 'Sync Failures',
                          count: offlineService.queue
                              .where((i) =>
                                  i.status == SubmissionSyncStatus.failed)
                              .length,
                          color: AppColors.priorityHighText,
                          bgColor: AppColors.priorityHighBg,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSyncing ? null : _handleManualSync,
                      icon: _isSyncing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.sync_rounded, size: 18),
                      label: Text(
                        _isSyncing
                            ? 'Synchronizing...'
                            : 'Sync Pending Data to Server',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Notification Preferences Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notification Preferences',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildSwitchTile(
                    title: 'Push Notifications',
                    subtitle: 'Receive system notifications on device',
                    value: widget.state.pushNotifications,
                    onChanged: (v) => widget.state.setPushNotifications(v),
                  ),
                  const Divider(height: 1),
                  _buildSwitchTile(
                    title: 'Task Deadlines & Reminders',
                    subtitle: 'Alerts for approaching random task target times',
                    value: widget.state.taskDeadlineAlerts,
                    onChanged: (v) => widget.state.setTaskDeadlineAlerts(v),
                  ),
                  const Divider(height: 1),
                  _buildSwitchTile(
                    title: 'Checklist Reminders',
                    subtitle: 'Shift start & closing SOP checklist prompts',
                    value: widget.state.checklistReminders,
                    onChanged: (v) => widget.state.setChecklistReminders(v),
                  ),
                  const Divider(height: 1),
                  _buildSwitchTile(
                    title: 'Section Cutoff Alerts (10:00 AM)',
                    subtitle: 'Warning 30 minutes before display cutoff',
                    value: widget.state.sectionCutoffAlerts,
                    onChanged: (v) => widget.state.setSectionCutoffAlerts(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Security & Biometrics Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Security & Access',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildSwitchTile(
                    title: 'Biometric Login',
                    subtitle: widget.state.isUpdatingBiometric
                        ? 'Syncing with server...'
                        : 'Use Fingerprint / Face ID for faster sign-in',
                    value: widget.state.biometricEnabled,
                    onChanged: _handleBiometricToggle,
                  ),
                  const Divider(height: 1),
                  _buildSwitchTile(
                    title: 'Remember Me',
                    subtitle: 'Keep session active on this supermarket device',
                    value: widget.state.rememberMe,
                    onChanged: (v) => widget.state.setRememberMe(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Quick Operations & Reports Navigation
            Material(
              color: Colors.white,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFF1F5F9)),
              ),
              child: Column(
                children: [
                  _buildActionTile(Icons.folder_special_rounded,
                      'Operations Reports Hub (Modules 1–9)', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) => ReportsHubScreen(state: widget.state),
                      ),
                    );
                  }),
                  const Divider(height: 1, indent: 56),
                  _buildActionTile(Icons.fact_check_rounded,
                      'Module 9: Section Registers Updates', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) => RegistersScreen(state: widget.state),
                      ),
                    );
                  }),
                  const Divider(height: 1, indent: 56),
                  _buildActionTile(Icons.storefront_rounded,
                      'Module 8: Daily Display Management', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) =>
                            DisplayManagementScreen(state: widget.state),
                      ),
                    );
                  }),
                  const Divider(height: 1, indent: 56),
                  _buildActionTile(Icons.warning_amber_rounded,
                      'Arrears & Missed SOP Reports', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) => const ArearsReportScreen(),
                      ),
                    );
                  }),
                  const Divider(height: 1, indent: 56),
                  _buildActionTile(
                      Icons.history_rounded, 'Task Submission History', () {
                    widget.state.setNavIndex(1);
                  }),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded,
                        color: AppColors.priorityHighText, size: 22),
                    title: Text(
                      'Log Out / Switch Account',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.priorityHighText,
                      ),
                    ),
                    subtitle: Text(
                      'End shift and return to Staff Login',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: AppColors.priorityHighText, size: 20),
                    onTap: _showLogoutDialog,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Branding footer
            const DayFreshLogo(scale: 0.9, isDarkBackground: false),
            const SizedBox(height: 8),
            Text(
              'StoreAutoPilot Supermarket SOP Platform\nVersion 3.2.0 • Staff Operational Edition',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: AppColors.textLight,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }

  Widget _buildSyncStatBox({
    required String label,
    required int count,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildBranchInfoItem(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primaryGreen, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 11, color: AppColors.textMuted),
                ),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppColors.primaryGreen,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryGreen, size: 22),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded,
          color: AppColors.textLight, size: 20),
      onTap: onTap,
    );
  }
}
