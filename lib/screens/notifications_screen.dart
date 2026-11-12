import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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

  final List<NotificationItem> _allNotifications = [
    NotificationItem(
      id: 'notif-1',
      title: 'Approaching Deadline: Stock Audit',
      message: 'Aisle 4 & 5 inventory audit is scheduled for 10:00 AM. Please submit your count.',
      timeAgo: '10m ago',
      icon: Icons.timer_outlined,
      iconColor: AppColors.priorityHighText,
      iconBg: AppColors.priorityHighBg,
      category: NotificationCategory.tasks,
      isUnread: true,
    ),
    NotificationItem(
      id: 'notif-2',
      title: 'Section Arrangement 10:00 AM Cutoff',
      message: 'Morning FEFO shelf arrangement photos must be uploaded before 10:00 AM cutoff.',
      timeAgo: '35m ago',
      icon: Icons.storefront_rounded,
      iconColor: const Color(0xFF0284C7),
      iconBg: const Color(0xFFE0F2FE),
      category: NotificationCategory.checklists,
      isUnread: true,
    ),
    NotificationItem(
      id: 'notif-3',
      title: 'Arrears Alert: 1:00 PM Checklist Expiry',
      message: 'Yesterday\'s Bakery temperature checklist has moved to Arrears and requires Admin token.',
      timeAgo: '1h ago',
      icon: Icons.warning_amber_rounded,
      iconColor: const Color(0xFFDC2626),
      iconBg: const Color(0xFFFEE2E2),
      category: NotificationCategory.arrears,
      isUnread: true,
    ),
    NotificationItem(
      id: 'notif-4',
      title: 'New Task Assigned: FEFO Tracking',
      message: 'Store Operations Supervisor assigned FEFO audit for dairy and chilled beverage racks.',
      timeAgo: '2h ago',
      icon: Icons.assignment_add,
      iconColor: const Color(0xFF16A34A),
      iconBg: const Color(0xFFDCFCE7),
      category: NotificationCategory.tasks,
    ),
    NotificationItem(
      id: 'notif-5',
      title: 'Submission Confirmed: Wastage Register',
      message: 'Daily wastage log submission (reg-1) was synchronized successfully to server.',
      timeAgo: '3h ago',
      icon: Icons.check_circle_outline_rounded,
      iconColor: const Color(0xFF16A34A),
      iconBg: const Color(0xFFDCFCE7),
      category: NotificationCategory.checklists,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          TextButton(
            onPressed: () {
              widget.state.clearNotifications();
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
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildNotificationList(_allNotifications),
          _buildNotificationList(
            _allNotifications.where((n) => n.category == NotificationCategory.tasks).toList(),
          ),
          _buildNotificationList(
            _allNotifications.where((n) => n.category == NotificationCategory.checklists).toList(),
          ),
          _buildNotificationList(
            _allNotifications.where((n) => n.category == NotificationCategory.arrears).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList(List<NotificationItem> items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.notifications_none_rounded, size: 48, color: AppColors.textLight),
            const SizedBox(height: 10),
            Text(
              'No notifications in this category',
              style: GoogleFonts.plusJakartaSans(
                color: AppColors.textMuted,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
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
                        Text(
                          item.timeAgo,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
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
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
