import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/notification_button.dart';
import '../../widgets/task_card.dart';
import '../gm/gm_task_creation_screen.dart';
import '../notifications_screen.dart';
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
  String _selectedExecutionLevelFilter = 'All';
  String _selectedBranchFilter = 'All';

  @override
  void initState() {
    super.initState();
    _activeTabIndex = widget.initialTabIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchTasksForActiveTab();
      }
    });
  }

  String? _statusForTabIndex(int index) {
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
    final level = _selectedExecutionLevelFilter != 'All'
        ? _selectedExecutionLevelFilter.toLowerCase().replaceAll('-', '_')
        : null;
    await widget.state.loadTasksByStatus(status: status, level: level);
  }

  String _getEmptyStateMessage() {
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

        // Apply level filter to compute accurate category counts
        final allTasksFiltered = widget.state.allTasks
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
        final query = _searchController.text.toLowerCase().trim();

        List<TaskItem> displayedTasks;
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

        if (_selectedBranchFilter != 'All') {
          displayedTasks = displayedTasks
              .where((t) => t.branch.toLowerCase().contains(_selectedBranchFilter.toLowerCase()))
              .toList();
        }

        if (query.isNotEmpty) {
          displayedTasks = displayedTasks
              .where((t) =>
                  t.title.toLowerCase().contains(query) ||
                  t.department.toLowerCase().contains(query) ||
                  t.assignedTo.toLowerCase().contains(query))
              .toList();
        }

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
              widget.state.isGeneralManager ? 'GM Tasks & Delegation' : 'All Tasks',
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
              // Scrollable Status Tabs: All | Pending | In Progress | Completed | Overdue
              Container(
                color: Colors.white,
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  children: [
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
                    const SizedBox(height: 6),
                    const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
                  ],
                ),
              ),

              // Execution Level Filter Chips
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
                          children: ['All', 'High-Level', 'Mid-Level', 'Lower-Level'].map((lvl) {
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

              // Search Bar & Branch Filter Button
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search by task, dept, assignee...',
                            hintStyle: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              color: AppColors.textLight,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.textLight,
                              size: 18,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 16),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: _selectedBranchFilter != 'All'
                            ? const Color(0xFFDCFCE7)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _selectedBranchFilter != 'All'
                              ? AppColors.primaryGreen
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.storefront_rounded,
                          color: _selectedBranchFilter != 'All'
                              ? AppColors.primaryGreen
                              : AppColors.textDark,
                          size: 18,
                        ),
                        tooltip: 'Filter by Branch',
                        onPressed: () => _showBranchFilterModal(context),
                      ),
                    ),
                  ],
                ),
              ),

              // Active filter indicator if any
              if (_selectedBranchFilter != 'All')
                Container(
                  width: double.infinity,
                  color: const Color(0xFFF1F5F9),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.filter_alt_rounded, size: 14, color: AppColors.primaryGreen),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Filtered Branch: $_selectedBranchFilter',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textDark),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => _selectedBranchFilter = 'All'),
                        child: const Icon(Icons.close_rounded, size: 14, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),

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
                                  return TaskCard(
                                    task: task,
                                    showDuePrefix: task.status == TaskStatus.pending,
                                    showSubmittedPrefix: task.status == TaskStatus.submitted,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => TaskDetailsScreen(
                                            task: task,
                                            state: widget.state,
                                          ),
                                        ),
                                      );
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

  void _showBranchFilterModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter by Authorized Branch',
                style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('All Branches'),
                trailing: _selectedBranchFilter == 'All'
                    ? const Icon(Icons.check, color: AppColors.primaryGreen)
                    : null,
                onTap: () {
                  setState(() => _selectedBranchFilter = 'All');
                  Navigator.pop(ctx);
                },
              ),
              ...widget.state.branches.map((b) {
                final isSel = _selectedBranchFilter == b.name;
                return ListTile(
                  title: Text(b.name, style: const TextStyle(fontSize: 13.5)),
                  trailing: isSel ? const Icon(Icons.check, color: AppColors.primaryGreen) : null,
                  onTap: () {
                    setState(() => _selectedBranchFilter = b.name);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
