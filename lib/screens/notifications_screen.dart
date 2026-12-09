import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';

enum NotificationCategory { all, tasks, checklists, arrears }

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final String timeAgo;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final NotificationCategory category;
  final bool isUnread;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timeAgo,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.category,
    this.isUnread = false,
  });

  factory NotificationItem.fromApiJson(Map<String, dynamic> json) {
    final idStr = json['id']?.toString() ?? '';
    final title = json['title']?.toString() ??
        json['subject']?.toString() ??
        'Notification';
    final message = json['message']?.toString() ??
        json['body']?.toString() ??
        json['details']?.toString() ??
        '';
    final rawType =
        (json['notification_type'] ?? json['type'] ?? json['category'] ?? '')
            .toString()
            .toLowerCase();
    final combined = '$rawType $title $message'.toLowerCase();

    NotificationCategory category = NotificationCategory.all;
    IconData icon = Icons.notifications_rounded;
    Color iconColor = AppColors.primaryGreen;
    Color iconBg = const Color(0xFFDCFCE7);

    if (combined.contains('arrear') || combined.contains('overdue') || combined.contains('cutoff')) {
      category = NotificationCategory.arrears;
      icon = Icons.warning_amber_rounded;
      iconColor = const Color(0xFFDC2626);
      iconBg = const Color(0xFFFEE2E2);
    } else if (combined.contains('checklist') || combined.contains('register') || combined.contains('section')) {
      category = NotificationCategory.checklists;
      icon = Icons.fact_check_rounded;
      iconColor = const Color(0xFF0284C7);
      iconBg = const Color(0xFFE0F2FE);
    } else if (combined.contains('task')) {
      category = NotificationCategory.tasks;
      icon = Icons.assignment_rounded;
      iconColor = const Color(0xFF16A34A);
      iconBg = const Color(0xFFDCFCE7);
    }

    String timeLabel = json['time_ago']?.toString() ?? '';
    if (timeLabel.isEmpty && json['created_at'] != null) {
      final dt = DateTime.tryParse(json['created_at'].toString())?.toLocal();
      if (dt != null) {
        timeLabel = DateFormat('MMM d, hh:mm a').format(dt);
      }
    }

    return NotificationItem(
      id: idStr,
      title: title,
      message: message,
      timeAgo: timeLabel,
      icon: icon,
      iconColor: iconColor,
      iconBg: iconBg,
      category: category,
      isUnread: json['is_read'] != true,
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  final AppState state;

  const NotificationsScreen({super.key, required this.state});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _lastLoadedTabIndex = 0;
  static const List<String> _tabCategories = [
    'all',
    'tasks',
    'checklists',
    'arrears',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadForTab(_tabController.index);
      }
    });
  }

  void _onTabChanged() {
    if (_tabController.index != _lastLoadedTabIndex) {
      _lastLoadedTabIndex = _tabController.index;
      _loadForTab(_lastLoadedTabIndex);
    }
  }

  Future<void> _loadForTab(int index) {
    _lastLoadedTabIndex = index;
    final category = _tabCategories[index];
    return widget.state.loadGmNotifications(
      category: category == 'all' ? null : category,
    );
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final allItems = widget.state
            .notificationsForCategory('all')
            .map(NotificationItem.fromApiJson)
            .toList();
        final taskItems = widget.state
            .notificationsForCategory('tasks')
            .map(NotificationItem.fromApiJson)
            .toList();
        final checklistItems = widget.state
            .notificationsForCategory('checklists')
            .map(NotificationItem.fromApiJson)
            .toList();
        final arrearsItems = widget.state
            .notificationsForCategory('arrears')
            .map(NotificationItem.fromApiJson)
            .toList();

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
              'Notifications & Alerts',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
                tooltip: 'Refresh Notifications',
                onPressed: () => _loadForTab(_tabController.index),
              ),
              TextButton(
                onPressed: () async {
                  await widget.state.markAllNotificationsReadWithApi();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All notifications marked as read')),
                  );
                },
                child: Text(
                  'Mark Read',
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700),
              tabs: const [
                Tab(text: 'All'),
                Tab(text: 'Tasks'),
                Tab(text: 'Checklists'),
                Tab(text: 'Arrears'),
              ],
            ),
          ),
          body: Stack(
            children: [
              TabBarView(
                controller: _tabController,
                children: [
                  _buildNotificationList(allItems, 'all'),
                  _buildNotificationList(taskItems, 'tasks'),
                  _buildNotificationList(checklistItems, 'checklists'),
                  _buildNotificationList(arrearsItems, 'arrears'),
                ],
              ),
              if (widget.state.isLoadingNotifications)
                Container(
                  color: AppColors.scaffoldBackground.withValues(alpha: 0.9),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotificationList(List<NotificationItem> items, String category) {
    Future<void> handleRefresh() => widget.state.loadGmNotifications(
          category: category == 'all' ? null : category,
        );

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: handleRefresh,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.notifications_none_rounded, size: 48, color: AppColors.textLight),
                  const SizedBox(height: 10),
                  Text(
                    'No notifications found',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppColors.textMuted,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: handleRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          return InkWell(
            onTap: item.isUnread && item.id.isNotEmpty
                ? () => widget.state.markNotificationReadWithApi(item.id)
                : null,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: item.isUnread ? AppColors.primaryGreen.withValues(alpha: 0.3) : const Color(0xFFF1F5F9),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: item.iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(item.icon, color: item.iconColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            if (item.timeAgo.isNotEmpty)
                              Text(
                                item.timeAgo,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: AppColors.textLight,
                                ),
                              ),
                          ],
                        ),
                        if (item.message.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.message,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
