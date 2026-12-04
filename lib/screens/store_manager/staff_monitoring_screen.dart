import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../staff/submitted_tasks_screen.dart';

class StaffMonitoringScreen extends StatefulWidget {
  final AppState state;

  const StaffMonitoringScreen({super.key, required this.state});

  @override
  State<StaffMonitoringScreen> createState() => _StaffMonitoringScreenState();
}

class _StaffMonitoringScreenState extends State<StaffMonitoringScreen> {
  String _selectedRoleFilter = 'All';
  final Set<String> _revealedPasswords = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.state.smStaffList.isEmpty) {
        widget.state.refreshSmDashboard();
      }
    });
  }

  void _showCreateStaffDialog() {
    final usernameCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final firstNameCtrl = TextEditingController();
    final lastNameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedRole = 'staff';
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Create Department Staff User',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: usernameCtrl,
                  decoration: const InputDecoration(labelText: 'Username *'),
                ),
                TextField(
                  controller: passwordCtrl,
                  decoration: const InputDecoration(labelText: 'Password *'),
                ),
                TextField(
                  controller: firstNameCtrl,
                  decoration: const InputDecoration(labelText: 'First Name'),
                ),
                TextField(
                  controller: lastNameCtrl,
                  decoration: const InputDecoration(labelText: 'Last Name'),
                ),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const [
                    DropdownMenuItem(value: 'staff', child: Text('Staff')),
                    DropdownMenuItem(value: 'asm', child: Text('ASM')),
                    DropdownMenuItem(value: 'supervisor', child: Text('Supervisor')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedRole = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: GmColors.primaryNavy),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (usernameCtrl.text.trim().isEmpty ||
                          passwordCtrl.text.trim().isEmpty) {
                        return;
                      }
                      setModalState(() => isSaving = true);
                      final user = widget.state.currentUser;
                      final created = await widget.state.createDmStaffUserWithApi({
                        'username': usernameCtrl.text.trim(),
                        'password': passwordCtrl.text.trim(),
                        'email': emailCtrl.text.trim(),
                        'first_name': firstNameCtrl.text.trim(),
                        'last_name': lastNameCtrl.text.trim(),
                        'role': selectedRole,
                        if (user.branchId != null) 'branch': user.branchId,
                        if (user.departmentId != null) 'department': user.departmentId,
                        'phone': phoneCtrl.text.trim(),
                      });
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            created != null
                                ? 'User "${usernameCtrl.text.trim()}" created via API.'
                                : 'Failed to create user via API.',
                          ),
                          backgroundColor: created != null
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFDC2626),
                        ),
                      );
                    },
              child: Text(
                isSaving ? 'Creating...' : 'Create User',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final branchName = widget.state.currentUser.storeBranch;
        final deptName = widget.state.currentUser.department;
        final staffList = widget.state.smStaffList;

        final roles = <String>{
          'All',
          ...staffList
              .map((u) => (u['role_display'] ?? u['role'] ?? '').toString())
              .where((r) => r.trim().isNotEmpty),
        }.toList();

        final filteredStaff = _selectedRoleFilter == 'All'
            ? staffList
            : staffList
                .where((u) =>
                    (u['role_display'] ?? u['role'] ?? '').toString() ==
                    _selectedRoleFilter)
                .toList();

        final totalTasks = widget.state.totalTasksCount;
        final completedTasks = widget.state.submittedTasksCount;
        final pendingTasks = widget.state.pendingTasksCount;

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
              'Department Team Management',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white),
                tooltip: 'Add Department Staff User',
                onPressed: _showCreateStaffDialog,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: GmColors.primaryNavy,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.person_add_rounded),
            label: Text(
              'Add Staff User',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
            onPressed: _showCreateStaffDialog,
          ),
          body: RefreshIndicator(
            color: GmColors.primaryNavy,
            onRefresh: () => widget.state.refreshSmDashboard(forceRefresh: true),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [GmColors.primaryNavy, GmColors.secondaryBlue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: GmColors.elevatedShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.storefront_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '$branchName • $deptName',
                                style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildSummaryItem('Team Members', '${staffList.length}', Icons.people_outline_rounded),
                              Container(width: 1, height: 24, color: Colors.white24),
                              _buildSummaryItem('Completed Tasks', '$completedTasks/$totalTasks', Icons.check_circle_outline_rounded),
                              Container(width: 1, height: 24, color: Colors.white24),
                              _buildSummaryItem('Pending Work', '$pendingTasks', Icons.pending_actions_rounded),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: roles.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final role = roles[i];
                        final isSelected = role == _selectedRoleFilter;
                        return ChoiceChip(
                          label: Text(role),
                          selected: isSelected,
                          onSelected: (val) {
                            if (val) setState(() => _selectedRoleFilter = role);
                          },
                          selectedColor: const Color(0xFF2563EB),
                          backgroundColor: Colors.white,
                          labelStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected ? Colors.white : AppColors.textDark,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Department Users (${filteredStaff.length})',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      Text(
                        'Live API Team Roster',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (widget.state.isLoadingSmDashboard && staffList.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (filteredStaff.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        'No team members returned from /users/ API for this scope.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  else
                    ...filteredStaff.map(_buildUserCard),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 4),
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final id = user['id']?.toString() ?? '';
    final first = user['first_name']?.toString() ?? '';
    final last = user['last_name']?.toString() ?? '';
    final combined = '$first $last'.trim();
    final name = user['full_name']?.toString().trim().isNotEmpty == true
        ? user['full_name'].toString().trim()
        : (user['name']?.toString().trim().isNotEmpty == true
            ? user['name'].toString().trim()
            : (combined.isNotEmpty ? combined : (user['username']?.toString() ?? 'Staff')));
    final username = user['username']?.toString() ?? '';
    final role = (user['role_display'] ?? user['role'] ?? 'staff').toString();
    final dept = user['department_name']?.toString() ?? widget.state.currentUser.department;
    final phone = user['phone']?.toString() ?? '';
    final visiblePassword = user['visible_password']?.toString() ?? '';
    final isRevealed = _revealedPasswords.contains(id);

    final initials = name
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .map((p) => p[0].toUpperCase())
        .take(2)
        .join();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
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
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFF0284C7).withValues(alpha: 0.12),
                child: Text(
                  initials.isNotEmpty ? initials : 'ST',
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF0284C7),
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      username.isNotEmpty ? '$role • @$username' : role,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  dept,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ],
          ),
          if (visiblePassword.isNotEmpty || phone.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  if (phone.isNotEmpty)
                    Expanded(
                      child: Text(
                        'Phone: $phone',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  if (visiblePassword.isNotEmpty) ...[
                    Text(
                      'Pass: ${isRevealed ? visiblePassword : '••••••'}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: GmColors.primaryNavy,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        isRevealed ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                        size: 16,
                        color: GmColors.primaryNavy,
                      ),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.only(left: 6),
                      onPressed: () {
                        setState(() {
                          if (isRevealed) {
                            _revealedPasswords.remove(id);
                          } else {
                            _revealedPasswords.add(id);
                          }
                        });
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF2563EB),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  textStyle: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                icon: const Icon(Icons.history_rounded, size: 15),
                label: const Text('Inspect Submitted Work'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SubmittedTasksScreen(state: widget.state),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
