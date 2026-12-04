import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/dayfresh_logo.dart';

class GmTaskCreationScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenDrawer;

  const GmTaskCreationScreen({
    super.key,
    required this.state,
    required this.onOpenDrawer,
  });

  @override
  State<GmTaskCreationScreen> createState() => _GmTaskCreationScreenState();
}

class _GmTaskCreationScreenState extends State<GmTaskCreationScreen> {
  final _formKey = GlobalKey<FormState>();

  late String _selectedBranch;
  late String _selectedDepartment;
  String _executionLevel = 'Mid-Level'; // 'Mid-Level' (SM/DM) or 'Lower-Level' (Staff)
  String _assignedTo = '';
  int? _selectedAssigneeId;
  bool _isSubmitting = false;

  final TextEditingController _taskNameController = TextEditingController();
  final TextEditingController _taskDetailsController = TextEditingController();

  DateTime _targetedExecutionDate = DateTime.now();
  DateTime _deadline = DateTime.now().add(const Duration(hours: 4));

  List<String> get _branches {
    final names = <String>{};
    if (widget.state.currentUser.storeBranch.trim().isNotEmpty) {
      names.add(widget.state.currentUser.storeBranch.trim());
    }
    for (final b in widget.state.branches) {
      if (b.name.trim().isNotEmpty) names.add(b.name.trim());
    }
    for (final mb in widget.state.masterBranches) {
      final name = mb['name']?.toString().trim() ?? '';
      if (name.isNotEmpty) names.add(name);
    }
    final list = names.toList();
    if (widget.state.isGeneralManager || widget.state.isStoreManager) {
      return ['All Branches', ...list];
    }
    return list.isNotEmpty ? list : [widget.state.currentUser.storeBranch];
  }

  List<String> get _departments {
    if (widget.state.isStoreManager) {
      final dept = widget.state.currentUser.department.trim();
      return [dept.isNotEmpty ? dept : 'Department'];
    }
    final names = <String>{};
    final matchingBranches =
        widget.state.branches.where((b) => b.name == _selectedBranch);
    if (matchingBranches.isNotEmpty &&
        matchingBranches.first.departments.isNotEmpty) {
      names.addAll(matchingBranches.first.departments);
    }
    for (final d in widget.state.departments) {
      if (d.name.trim().isNotEmpty) names.add(d.name.trim());
    }
    for (final md in widget.state.masterDepartments) {
      final name = md['name']?.toString().trim() ?? '';
      if (name.isNotEmpty) names.add(name);
    }
    return ['All Departments', ...names];
  }

  @override
  void initState() {
    super.initState();
    if (widget.state.isStoreManager) {
      _selectedBranch = widget.state.currentUser.storeBranch;
      // Store Manager / DM creates tasks directly for Lower-Level Staff in own department
      _executionLevel = 'Lower-Level';
      _selectedDepartment = _departments.first;
    } else {
      final availableBranches = _branches;
      _selectedBranch = availableBranches.length > 1
          ? availableBranches[1]
          : (availableBranches.isNotEmpty ? availableBranches.first : 'All Branches');
      _executionLevel = 'Mid-Level';
      final availableDepts = _departments;
      _selectedDepartment = availableDepts.length > 1
          ? availableDepts[1]
          : (availableDepts.isNotEmpty ? availableDepts.first : 'All Departments');
    }
    _updateAssigneeList();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (widget.state.branches.isEmpty) {
        await widget.state.refreshGmMonitoringBranches();
      }
      if (widget.state.departments.isEmpty) {
        await widget.state.refreshGmMonitoringDepartments();
      }
      if (mounted) {
        setState(() {
          if (!_branches.contains(_selectedBranch)) {
            _selectedBranch =
                _branches.length > 1 ? _branches[1] : _branches.first;
          }
          if (!_departments.contains(_selectedDepartment)) {
            _selectedDepartment =
                _departments.length > 1 ? _departments[1] : _departments.first;
          }
        });
        await _fetchAssignableUsers();
      }
    });
  }

  Future<void> _fetchAssignableUsers() async {
    final bool allBr = _selectedBranch == 'All Branches';
    final bool allDept = _selectedDepartment == 'All Departments';
    final int? branchId = allBr ? null : widget.state.resolveBranchId(_selectedBranch);
    final int? deptId = widget.state.isStoreManager
        ? (widget.state.currentUser.departmentId ??
            widget.state.resolveDepartmentId(_selectedDepartment))
        : (allDept ? null : widget.state.resolveDepartmentId(_selectedDepartment));
    final levelParam = _executionLevel.toLowerCase().contains('lower')
        ? 'lower_level'
        : 'mid_level';
    final users = await widget.state.loadGmAssignableUsers(
      branch: branchId,
      department: deptId,
      level: levelParam,
    );
    if (!mounted) return;
    setState(() {
      if (users.isNotEmpty) {
        _assignedTo = users.first.displayLabel;
        _selectedAssigneeId = users.first.id;
      } else {
        _updateAssigneeList();
      }
    });
  }

  @override
  void dispose() {
    _taskNameController.dispose();
    _taskDetailsController.dispose();
    super.dispose();
  }

  void _updateAssigneeList() {
    final apiUsers = widget.state.assignableUsers;
    if (apiUsers.isNotEmpty) {
      _assignedTo = apiUsers.first.displayLabel;
      _selectedAssigneeId = apiUsers.first.id;
      return;
    }
    _selectedAssigneeId = null;
    if (_selectedBranch == 'All Branches' ||
        _selectedDepartment == 'All Departments') {
      _assignedTo = 'All Matching Personnel (Bulk Dispatch)';
    } else {
      _assignedTo = 'No assignable users found';
    }
  }

  List<String> _getAvailableAssignees() {
    final apiUsers = widget.state.assignableUsers;
    if (apiUsers.isNotEmpty) {
      return apiUsers.map((u) => u.displayLabel).toList();
    }
    if (_selectedBranch == 'All Branches' ||
        _selectedDepartment == 'All Departments') {
      return const ['All Matching Personnel (Bulk Dispatch)'];
    }
    return const ['No assignable users found'];
  }

  void _pickTargetDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetedExecutionDate,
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
        _targetedExecutionDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _targetedExecutionDate.hour,
          _targetedExecutionDate.minute,
        );
      });
    }
  }

  void _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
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
        _deadline = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _deadline.hour,
          _deadline.minute,
        );
      });
    }
  }

  void _createTask() async {
    if (_isSubmitting) return;

    if (_deadline.isBefore(_targetedExecutionDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text('Deadline cannot be earlier than targeted execution date!'),
              ),
            ],
          ),
          backgroundColor: Color(0xFFDC2626),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _isSubmitting = true);

      final branchId = widget.state.resolveBranchId(_selectedBranch);
      final departmentId = widget.state.resolveDepartmentId(_selectedDepartment);

      final bool success;
      if (widget.state.isStoreManager) {
        success = await widget.state.delegateTaskBySmWithApi(
          branch: _selectedBranch,
          branchId: branchId,
          title: _taskNameController.text.trim(),
          details: _taskDetailsController.text.trim(),
          targetExecutionDate: _targetedExecutionDate,
          deadline: _deadline,
          department: _selectedDepartment,
          departmentId: widget.state.currentUser.departmentId ?? departmentId,
          executionLevel: _executionLevel,
          assignedTo: _assignedTo,
          assigneeId: _selectedAssigneeId,
        );
      } else {
        success = await widget.state.createGmTaskWithApi(
          branch: _selectedBranch,
          branchId: branchId,
          title: _taskNameController.text.trim(),
          details: _taskDetailsController.text.trim(),
          targetExecutionDate: _targetedExecutionDate,
          deadline: _deadline,
          department: _selectedDepartment,
          departmentId: departmentId,
          executionLevel: _executionLevel,
          assignedTo: _assignedTo,
          assigneeId: _selectedAssigneeId,
        );
      }

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                success ? Icons.check_circle_rounded : Icons.cloud_done_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  success
                    ? 'Task "${_taskNameController.text.trim()}" dispatched via API to $_assignedTo!'
                    : 'Failed to create task via API. Please verify inputs and network.',
                ),
              ),
            ],
          ),
          backgroundColor: success ? GmColors.primaryNavy : const Color(0xFFDC2626),
          duration: const Duration(seconds: 3),
        ),
      );

      _taskNameController.clear();
      _taskDetailsController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetStr = DateFormat('MMM d, y (hh:mm a)').format(_targetedExecutionDate);
    final deadlineStr = DateFormat('MMM d, y (hh:mm a)').format(_deadline);

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) => Scaffold(
      backgroundColor: GmColors.background,
      appBar: AppBar(
        backgroundColor: GmColors.primaryNavy,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 26),
          onPressed: widget.onOpenDrawer,
        ),
        title: Row(
          children: [
            const DayFreshLogo(scale: 0.85, isDarkBackground: true),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: GmColors.secondaryBlue,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'GM HQ',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        actions: [
          // User Details and Icon (From user's spreadsheet header: Branding on left, User Details on right)
          PopupMenuButton<String>(
            tooltip: 'User Details',
            icon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: const Icon(Icons.person, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_drop_down, color: Colors.white, size: 20),
              ],
            ),
            onSelected: (val) {
              if (val == 'logout') {
                widget.state.logout();
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.state.currentUser.name,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      widget.state.currentUser.role,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Log Out'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Interface Header Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: widget.state.isStoreManager
                      ? [const Color(0xFF1E3A8A), const Color(0xFF2563EB)]
                      : [const Color(0xFF0F172A), const Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: widget.state.isStoreManager
                          ? Colors.white.withValues(alpha: 0.2)
                          : const Color(0xFFD97706).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      widget.state.isStoreManager
                          ? Icons.storefront_rounded
                          : Icons.admin_panel_settings_rounded,
                      color: widget.state.isStoreManager ? Colors.white : const Color(0xFFFBBF24),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.state.isStoreManager
                              ? 'Store Manager Task Assignment'
                              : 'General Manager Control Hub',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.state.isStoreManager
                              ? 'Assign operational tasks directly to department leads and floor staff in your store.'
                              : 'Create and assign operational tasks directly to department managers and store teams.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            color: Colors.white70,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Section Header: A: Tasks Module - Create New Task
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'MODULE A',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Create New Task',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Supervisors & MA',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Quick Task Presets
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildQuickPresetChip(
                    label: 'Audit Inventory Section',
                    icon: Icons.inventory_2_outlined,
                    onTap: () {
                      setState(() {
                        _taskNameController.text = 'Audit Inventory Section';
                        _taskDetailsController.text = 'Conduct full inventory audit and report discrepancies';
                        _executionLevel = 'Mid-Level';
                        if (_departments.any((d) => d.toLowerCase().contains('inventory'))) {
                          _selectedDepartment = _departments.firstWhere((d) => d.toLowerCase().contains('inventory'));
                        }
                        _updateAssigneeList();
                      });
                      _fetchAssignableUsers();
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildQuickPresetChip(
                    label: 'Promotional End-Cap Display',
                    icon: Icons.view_column_rounded,
                    onTap: () {
                      setState(() {
                        _taskNameController.text = 'End-Cap Promotional Display Re-arrangement';
                        _taskDetailsController.text = 'Re-align promotional end-cap fixtures according to weekly flyer priorities and update shelf talkers.';
                        _updateAssigneeList();
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildQuickPresetChip(
                    label: 'Cold Storage Audit',
                    icon: Icons.ac_unit_rounded,
                    onTap: () {
                      setState(() {
                        _taskNameController.text = 'Cold Storage Compressor & Temp Log';
                        _taskDetailsController.text = 'Inspect chiller and freezer unit digital loggers and record temperature compliance in the register.';
                        if (_departments.any((d) => d.contains('Dairy'))) {
                          _selectedDepartment = _departments.firstWhere((d) => d.contains('Dairy'));
                        }
                        _updateAssigneeList();
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Form Card matching the GM Interface Spreadsheet exactly
            Container(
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
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Branch Dropdown (supports single branch or All Branches bulk dispatch)
                    _buildFieldLabel('Branch (Select specific branch or All Branches)'),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      key: ValueKey('branch-$_selectedBranch-${_branches.length}'),
                      initialValue: _branches.contains(_selectedBranch)
                          ? _selectedBranch
                          : _branches.first,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.storefront_rounded, size: 20),
                      ),
                      items: _branches
                          .map((b) => DropdownMenuItem(
                                value: b,
                                child: Text(
                                  b,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedBranch = val;
                            if (!_departments.contains(_selectedDepartment)) {
                              _selectedDepartment = _departments.first;
                            }
                            _updateAssigneeList();
                          });
                          _fetchAssignableUsers();
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    // 2. Tasks Name (Text Field)
                    _buildFieldLabel('Tasks Name (Text Field)'),
                    TextFormField(
                      controller: _taskNameController,
                      decoration: InputDecoration(
                        hintText: 'e.g. End-Cap Promotional Display Re-arrangement',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter task name' : null,
                    ),
                    const SizedBox(height: 14),

                    // 3. Tasks Details (Paragraph)
                    _buildFieldLabel('Tasks Details (Paragraph)'),
                    TextFormField(
                      controller: _taskDetailsController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Describe target SKUs, planogram specifications, and expected checklist compliance...',
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter task details' : null,
                    ),
                    const SizedBox(height: 14),

                    // 4 & 5. Targeted Execution Date & Deadline (Date pickers)
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFieldLabel('Targeted Execution Date'),
                              InkWell(
                                onTap: _pickTargetDate,
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFFCBD5E1)),
                                    color: const Color(0xFFF8FAFC),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.play_circle_outline_rounded, size: 18, color: AppColors.primaryGreen),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          targetStr,
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFieldLabel('Deadline'),
                              InkWell(
                                onTap: _pickDeadline,
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFFCBD5E1)),
                                    color: const Color(0xFFF8FAFC),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.alarm_rounded, size: 18, color: Color(0xFFEF4444)),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          deadlineStr,
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 6. Department (Locked for DM to own department; dropdown with "All Departments" for GM)
                    _buildFieldLabel(widget.state.isStoreManager
                        ? 'Assigned Department (DM Scope)'
                        : 'Department'),
                    if (widget.state.isStoreManager)
                      TextFormField(
                        initialValue: _selectedDepartment,
                        enabled: false,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          prefixIcon: const Icon(Icons.category_rounded, size: 20, color: Color(0xFF2563EB)),
                          helperText: 'Store Managers / DM create tasks strictly within their assigned department',
                        ),
                      )
                    else
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        key: ValueKey('dept-$_selectedBranch-$_selectedDepartment'),
                        initialValue: _departments.contains(_selectedDepartment) ? _departments.firstWhere((d) => d == _selectedDepartment) : _departments.first,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          prefixIcon: const Icon(Icons.category_rounded, size: 20),
                        ),
                        items: _departments
                            .map((d) => DropdownMenuItem(
                                  value: d,
                                  child: Text(
                                    d,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedDepartment = val;
                              _updateAssigneeList();
                            });
                            _fetchAssignableUsers();
                          }
                        },
                      ),
                    const SizedBox(height: 14),

                    // 7. Execution Level (GM only: Mid-Level [SM/DM] or Lower-Level [Staff via SM/DM])
                    if (widget.state.isGeneralManager) ...[
                      _buildFieldLabel('Execution Level'),
                      Row(
                        children: [
                          // Mid-Level Option (Store Manager / Department Manager)
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _executionLevel = 'Mid-Level';
                                  _updateAssigneeList();
                                });
                                _fetchAssignableUsers();
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                                decoration: BoxDecoration(
                                  color: _executionLevel == 'Mid-Level'
                                      ? const Color(0xFFE8F5E9)
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _executionLevel == 'Mid-Level'
                                        ? AppColors.primaryGreen
                                        : const Color(0xFFE2E8F0),
                                    width: _executionLevel == 'Mid-Level' ? 1.8 : 1.0,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          _executionLevel == 'Mid-Level'
                                              ? Icons.radio_button_checked
                                              : Icons.radio_button_off,
                                          size: 16,
                                          color: _executionLevel == 'Mid-Level'
                                              ? AppColors.primaryGreen
                                              : AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            'Mid-Level',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: _executionLevel == 'Mid-Level'
                                                  ? AppColors.primaryGreen
                                                  : AppColors.textDark,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Assigned directly to SM / DM',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10.5,
                                        color: AppColors.textMuted,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Lower-Level Option (Notifies Dept / SM to forward to Staff)
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _executionLevel = 'Lower-Level';
                                  _updateAssigneeList();
                                });
                                _fetchAssignableUsers();
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                                decoration: BoxDecoration(
                                  color: _executionLevel == 'Lower-Level'
                                      ? const Color(0xFFEFF6FF)
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _executionLevel == 'Lower-Level'
                                        ? const Color(0xFF0284C7)
                                        : const Color(0xFFE2E8F0),
                                    width: _executionLevel == 'Lower-Level' ? 1.8 : 1.0,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          _executionLevel == 'Lower-Level'
                                              ? Icons.radio_button_checked
                                              : Icons.radio_button_off,
                                          size: 16,
                                          color: _executionLevel == 'Lower-Level'
                                              ? const Color(0xFF0284C7)
                                              : AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            'Lower-Level',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: _executionLevel == 'Lower-Level'
                                                  ? const Color(0xFF0284C7)
                                                  : AppColors.textDark,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Notifies target Dept / SM for Staff',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10.5,
                                        color: AppColors.textMuted,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 8. Assigned To (Dynamic dropdown based on execution level and department)
                    _buildFieldLabel('Assigned To'),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      key: ValueKey('$_executionLevel-$_selectedDepartment-$_selectedBranch-${widget.state.assignableUsers.length}'),
                      initialValue: _getAvailableAssignees().contains(_assignedTo)
                          ? _assignedTo
                          : _getAvailableAssignees().first,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.person_pin_rounded, size: 20),
                      ),
                      items: _getAvailableAssignees()
                          .map((a) => DropdownMenuItem(
                                value: a,
                                child: Text(
                                  a,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _assignedTo = val;
                            final matched = widget.state.assignableUsers.where(
                              (u) => u.displayLabel == val,
                            );
                            _selectedAssigneeId = matched.isNotEmpty
                                ? matched.first.id
                                : null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 22),

                    // Create Button (Create button from spreadsheet bottom right)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: GmColors.primaryNavy,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                        ),
                        onPressed: _isSubmitting ? null : _createTask,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Create Task',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // GM Dispatched Tasks Log
            Text(
              'Dispatched Tasks Overview (${widget.state.pendingTasks.length} Pending)',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 10),

            ...widget.state.pendingTasks.take(5).map((t) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            t.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Pending Execution',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFF97316)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${t.department} • Assigned To: ${t.assignedTo}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 30),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildQuickPresetChip({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFCBD5E1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: GmColors.secondaryBlue),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: GmColors.primaryNavy,
              ),
            ),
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
          color: AppColors.textDark,
        ),
      ),
    );
  }
}
