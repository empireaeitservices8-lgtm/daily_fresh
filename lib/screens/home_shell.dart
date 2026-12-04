import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';
import 'staff/all_tasks_screen.dart';
import 'staff/checklist_screen.dart';
import 'staff/dashboard_screen.dart';
import 'staff/sections_screen.dart';
import 'gm/gm_dashboard_screen.dart';
import 'gm/gm_operations_screen.dart';
import 'more_screen.dart';
import 'store_manager/reports_hub_screen.dart';
import 'store_manager/sm_hub_screen.dart';

class HomeShell extends StatefulWidget {
  final AppState state;

  const HomeShell({super.key, required this.state});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    // Pre-fetch live dashboard summary and pending tasks safely after first frame build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          !widget.state.isGeneralManager &&
          !widget.state.isStoreManager) {
        widget.state.loadDashboardSummary();
        widget.state.loadPendingTasks();
      }
    });
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final currentIndex = widget.state.currentNavIndex;
        final isGM = widget.state.isGeneralManager;
        final isSM = widget.state.isStoreManager;

        Widget currentScreen;
        if (isGM) {
          switch (currentIndex) {
            case 0:
              currentScreen = GmDashboardScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
              break;
            case 1:
              currentScreen = AllTasksScreen(
                state: widget.state,
                showBottomNav: false,
              );
              break;
            case 2:
              currentScreen = GmOperationsScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
              break;
            case 3:
              currentScreen = MoreScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
              break;
            default:
              currentScreen = GmDashboardScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
          }
        } else if (isSM) {
          switch (currentIndex) {
            case 0:
              currentScreen = SmHubScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
              break;
            case 1:
              currentScreen = AllTasksScreen(
                state: widget.state,
                showBottomNav: false,
              );
              break;
            case 2:
              currentScreen = ReportsHubScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
              break;
            case 3:
              currentScreen = MoreScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
              break;
            default:
              currentScreen = SmHubScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
          }
        } else {
          switch (currentIndex) {
            case 0:
              currentScreen = DashboardScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
                onNavigateTab: (index) => widget.state.setNavIndex(index),
              );
              break;
            case 1:
              currentScreen = AllTasksScreen(
                state: widget.state,
                showBottomNav: false,
              );
              break;
            case 2:
              currentScreen = ChecklistScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
              break;
            case 3:
              currentScreen = SectionsScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
              break;
            case 4:
              currentScreen = MoreScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
              );
              break;
            default:
              currentScreen = DashboardScreen(
                state: widget.state,
                onOpenDrawer: _openDrawer,
                onNavigateTab: (index) => widget.state.setNavIndex(index),
              );
          }
        }

        return Scaffold(
          key: _scaffoldKey,
          drawer: AppDrawer(
            state: widget.state,
            onNavigate: (index) {
              widget.state.setNavIndex(index);
            },
          ),
          body: currentScreen,
          bottomNavigationBar: DayFreshBottomNav(
            currentIndex: currentIndex,
            isGeneralManager: isGM,
            isStoreManager: isSM,
            onTabSelected: (index) {
              widget.state.setNavIndex(index);
            },
          ),
        );
      },
    );
  }
}
