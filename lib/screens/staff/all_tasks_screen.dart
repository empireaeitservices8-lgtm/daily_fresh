import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/notification_button.dart';
import '../../widgets/task_card.dart';
import '../../widgets/task_filter_bar.dart';
import '../gm/gm_task_creation_screen.dart';
import '../notifications_screen.dart';
import 'submit_task_screen.dart';
import 'task_details_screen.dart';

class AllTasksScreen extends StatefulWidget {
  final AppState state;
  final int initialTabIndex;
  final bool showBottomNav;

  const AllTasksScreen({
    super.key,
    required this.state,
    this.initialTabIndex = 0,
    this.showBottomNav = false,
  });

  @override
  State<AllTasksScreen> createState() => _AllTasksScreenState();
}

class _AllTasksScreenState extends State<AllTasksScreen> {
  late int _activeTabIndex;
  final TextEditingController _searchController = TextEditingController();
  final TaskFilterCriteria _filterCriteria = TaskFilterCriteria();
  String _selectedExecutionLevelFilter = 'All';

  bool get _isStaff =>
      !widget.state.isGeneralManager && !widget.state.isStoreManager;

  @override
  void initState() {
    super.initState();
    if (_isStaff) {
      // Staff Task Module (Card 1): 0 = Random Tasks Pending, 1 = Task Completed
      _activeTabIndex = (widget.initialTabIndex == 1 || widget.initialTabIndex == 3) ? 1 : 0;
    } else {
      _activeTabIndex = widget.initialTabIndex;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchTasksForActiveTab();
      }
    });
  }

  String? _statusForTabIndex(int index) {
    if (_isStaff) {
      return index == 1 ? 'completed' : 'pending';
    }
    switch (index) {
      case 1:
        return 'pending';
      case 2:
        return 'inprogress';
      case 3:
        return 'completed';
      case 4:
        return 'overdue';
      default:
        return null;
    }
  }

  Future<void> _fetchTasksForActiveTab() async {
    final status = _statusForTabIndex(_activeTabIndex);
    final level = (!_isStaff && _selectedExecutionLevelFilter != 'All')
        ? _selectedExecutionLevelFilter.toLowerCase().replaceAll('-', '_')
        : null;
    await widget.state.loadTasksByStatus(status: status, level: level);
  }

  String _getEmptyStateMessage() {
    if (_isStaff) {
      return _activeTabIndex == 1
          ? 'No completed tasks in log yet'
          : 'No pending random tasks assigned';
    }
    switch (_activeTabIndex) {
      case 1:
        return 'No pending tasks found';
      case 2:
        return 'No in-progress tasks found';
      case 3:
        return 'No completed tasks found';
      case 4:
        return 'No overdue tasks found';
      default:
        return 'No tasks found matching criteria';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        // Helper to check if task matches execution level filter
        bool matchesLevel(String taskLevel, String filterLevel) {
          if (filterLevel == 'All') return true;
          final t = taskLevel.toLowerCase().replaceAll('-', '').replaceAll('_', '').trim();
          final f = filterLevel.toLowerCase().replaceAll('-', '').replaceAll('_', '').trim();
          return t.contains(f) || f.contains(t);
        }

        // Apply level filter for GM/SM; for Staff, tasks are automatically scoped by Branch & Department
        final allTasksFiltered = _isStaff
            ? List<TaskItem>.from(widget.state.allTasks)
            : widget.state.allTasks
                .where((t) => matchesLevel(t.executionLevel, _selectedExecutionLevelFilter))
                .toList();

        final int totalCount = allTasksFiltered.isNotEmpty
            ? allTasksFiltered.length
            : (widget.state.totalTasksCount > 0
                ? widget.state.totalTasksCount
                : widget.state.pendingTasksQueueCount);
        final int pendingCount = allTasksFiltered.isNotEmpty
            ? allTasksFiltered.where((t) => t.status == TaskStatus.pending).length
            : widget.state.pendingTasksQueueCount;
        final int inProgressCount = allTasksFiltered.where((t) => t.status == TaskStatus.inProgress).length;
        final int completedCount = allTasksFiltered.where((t) => t.status == TaskStatus.completed || t.status == TaskStatus.submitted).length;
        final int overdueCount = allTasksFiltered.isNotEmpty
            ? allTasksFiltered.where((t) => t.status == TaskStatus.overdue).length
            : widget.state.overdueTasksCount;
        final int staffPendingTotal = allTasksFiltered
            .where((t) =>
                t.status == TaskStatus.pending ||
                t.status == TaskStatus.inProgress ||
                t.status == TaskStatus.overdue)
            .length;

        List<TaskItem> displayedTasks;
        if (_isStaff) {
          if (_activeTabIndex == 1) {
            // Tab B: Task Completed (Read-only log of historically submitted tasks)
            displayedTasks = allTasksFiltered
                .where((t) => t.status == TaskStatus.completed || t.status == TaskStatus.submitted)
                .toList();
          } else {
            // Tab A: Random Tasks Pending (View and submit outstanding tasks)
            displayedTasks = allTasksFiltered
                .where((t) =>
                    t.status == TaskStatus.pending ||
                    t.status == TaskStatus.inProgress ||
                    t.status == TaskStatus.overdue)
                .toList();
          }
        } else {
          switch (_activeTabIndex) {
            case 1:
              displayedTasks = allTasksFiltered.where((t) => t.status == TaskStatus.pending).toList();
              break;
            case 2:
              displayedTasks = allTasksFiltered.where((t) => t.status == TaskStatus.inProgress).toList();
              break;
            case 3:
              displayedTasks = allTasksFiltered.where((t) => t.status == TaskStatus.completed || t.status == TaskStatus.submitted).toList();
              break;
            case 4:
              displayedTasks = allTasksFiltered.where((t) => t.status == TaskStatus.overdue).toList();
              break;
            default:
              displayedTasks = allTasksFiltered;
          }
        }

        // Apply Common Filter Options (Branch, Department, Date, Task, Employee, Task Status)
        displayedTasks = _filterCriteria.apply(displayedTasks);

        // Build available filter options dynamically from state & tasks
        final branchOptions = <String>{
          ...widget.state.branches.map((b) => b.name),
          ...widget.state.allTasks.map((t) => t.branch).where((b) => b.trim().isNotEmpty),
        }.toList()
          ..sort();
        final departmentOptions = <String>{
          ...widget.state.allTasks.map((t) => t.department).where((d) => d.trim().isNotEmpty),
        }.toList()
          ..sort();
        final employeeOptions = <String>{
          ...widget.state.allTasks.map((t) => t.assignedTo).where((e) => e.trim().isNotEmpty),
          ...widget.state.allTasks.map((t) => t.submitterName).where((e) => e.trim().isNotEmpty),
        }.toList()
          ..sort();

        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          appBar: AppBar(
            backgroundColor: AppColors.primaryGreen,
            elevation: 0,
            leading: Navigator.canPop(context)
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null,
            title: Text(
              widget.state.isGeneralManager
                  ? 'GM Task Creation & Overview'
                  : (widget.state.isStoreManager
                      ? 'Store Manager Tasks'
                      : 'Task Module'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            centerTitle: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
                tooltip: 'Refresh Tasks',
                onPressed: _fetchTasksForActiveTab,
              ),
              NotificationBellButton(
                count: widget.state.unreadNotifications,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotificationsScreen(state: widget.state),
                    ),
                  );
                },
              ),
              const SizedBox(width: 4),
            ],
          ),
          bottomNavigationBar: widget.showBottomNav
              ? DayFreshBottomNav(
                  currentIndex: widget.state.currentNavIndex,
                  onTabSelected: (index) {
                    widget.state.setNavIndex(index);
                  },
                )
              : null,
          floatingActionButton: (widget.state.isStoreManager || widget.state.isGeneralManager)
              ? FloatingActionButton.extended(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_task_rounded),
                  label: Text(
                    widget.state.isGeneralManager ? 'Create New Task' : 'Assign Task',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(
                            backgroundColor: AppColors.primaryGreen,
                            leading: IconButton(
                              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            title: Text(
                              widget.state.isGeneralManager ? 'GM - Create New Task' : 'Assign Task',
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          body: GmTaskCreationScreen(
                            state: widget.state,
                            onOpenDrawer: () {},
                          ),
                        ),
                      ),
                    );
                  },
                )
              : null,
          body: Column(
            children: [
              // Staff Role-Based Branch & Department Scope Banner
              if (_isStaff)
                Container(
                  width: double.infinity,
                  color: const Color(0xFFECFDF5),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_user_rounded, size: 16, color: AppColors.primaryGreen),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${widget.state.currentUser.storeBranch}  •  ${widget.state.currentUser.department}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF065F46),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

              // Tabs: Staff Card 1 (Tab A: Random Tasks Pending | Tab B: Task Completed) vs GM/SM 5 Tabs
              Container(
                color: Colors.white,
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  children: [
                    if (_isStaff)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildStaffTab(
                                0,
                                'Random Tasks Pending',
                                staffPendingTotal,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStaffTab(
                                1,
                                'Task Completed',
                                completedCount,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          children: [
                            _buildTabChip(0, 'All ($totalCount)'),
                            _buildTabChip(1, 'Pending ($pendingCount)'),
                            _buildTabChip(2, 'In Progress ($inProgressCount)'),
                            _buildTabChip(3, 'Completed ($completedCount)'),
                            _buildTabChip(4, 'Overdue ($overdueCount)'),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
                  ],
                ),
              ),

              if (_isStaff && _activeTabIndex == 1)
                Container(
                  width: double.infinity,
                  color: const Color(0xFFF8FAFC),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Text(
                        'Read-only log of historically submitted tasks',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

              // Execution Level Filter Chips (GM / SM only)
              if (!_isStaff)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Text(
                        'Level: ',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: ['All', 'Mid-Level', 'Lower-Level'].map((lvl) {
                              final isSel = _selectedExecutionLevelFilter == lvl;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(
                                    lvl,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                      color: isSel ? Colors.white : AppColors.textDark,
                                    ),
                                  ),
                                  selected: isSel,
                                  selectedColor: AppColors.primaryGreen,
                                  backgroundColor: const Color(0xFFF8FAFC),
                                  onSelected: (val) {
                                    setState(() => _selectedExecutionLevelFilter = val ? lvl : 'All');
                                    _fetchTasksForActiveTab();
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // GM & Store Manager (DM) Task Overview Strip (Created / Pending / Completed / Arrears)
              if (!_isStaff)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: Row(
                    children: [
                      _buildOverviewStatPill('Total', totalCount, const Color(0xFF1E293B), const Color(0xFFF1F5F9)),
                      const SizedBox(width: 6),
                      _buildOverviewStatPill('Pending', pendingCount, const Color(0xFFD97706), const Color(0xFFFEF3C7)),
                      const SizedBox(width: 6),
                      _buildOverviewStatPill('Submitted', completedCount, const Color(0xFF16A34A), const Color(0xFFDCFCE7)),
                      const SizedBox(width: 6),
                      _buildOverviewStatPill('Arrears', overdueCount + widget.state.arrearsCount, const Color(0xFFDC2626), const Color(0xFFFEE2E2)),
                    ],
                  ),
                ),

              // Common Filter Options: Branch, Department, Date, Task, Employee, Task Status
              CommonTaskFilterBar(
                criteria: _filterCriteria,
                taskSearchController: _searchController,
                branches: branchOptions,
                departments: departmentOptions,
                employees: employeeOptions,
                showBranchFilter: true,
                showDepartmentFilter: true,
                showEmployeeFilter: true,
                showStatusFilter: true,
                onChanged: () => setState(() {}),
              ),
              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

              // Task Cards List
              Expanded(
                child: widget.state.isLoadingTasks
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryGreen,
                        ),
                      )
                    : RefreshIndicator(
                        color: AppColors.primaryGreen,
                        onRefresh: _fetchTasksForActiveTab,
                        child: displayedTasks.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height: MediaQuery.of(context).size.height * 0.15,
                                  ),
                                  Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.assignment_outlined,
                                          size: 44,
                                          color: AppColors.textLight,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          _getEmptyStateMessage(),
                                          style: GoogleFonts.plusJakartaSans(
                                            color: AppColors.textMuted,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                itemCount: displayedTasks.length,
                                itemBuilder: (context, index) {
                                  final task = displayedTasks[index];
                                  final isCompletedTask =
                                      task.status == TaskStatus.completed ||
                                      task.status == TaskStatus.submitted;
                                  return TaskCard(
                                    task: task,
                                    showDuePrefix: !isCompletedTask,
                                    showSubmittedPrefix: isCompletedTask,
                                    onTap: () {
                                      if (_isStaff && !isCompletedTask) {
                                        // System Action: selecting an active pending task opens submission form with auto-filled fields
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => SubmitTaskScreen(
                                              task: task,
                                              state: widget.state,
                                            ),
                                          ),
                                        );
                                      } else {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => TaskDetailsScreen(
                                              task: task,
                                              state: widget.state,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  );
                                },
                              ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStaffTab(int index, String title, int count) {
    final bool isSelected = _activeTabIndex == index;
    return GestureDetector(
      onTap: () {
        if (_activeTabIndex != index) {
          setState(() => _activeTabIndex = index);
          _fetchTasksForActiveTab();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textDark,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.22)
                    : Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.primaryGreen,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabChip(int index, String label) {
    final bool isSelected = _activeTabIndex == index;
    return GestureDetector(
      onTap: () {
        if (_activeTabIndex != index) {
          setState(() => _activeTabIndex = index);
          _fetchTasksForActiveTab();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textDark,
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewStatPill(
      String label, int count, Color textColor, Color bgColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
