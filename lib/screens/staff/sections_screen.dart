import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/notification_button.dart';
import '../notifications_screen.dart';
import 'display_management_screen.dart';

class StoreSection {
  final String name;
  final String code;
  final String supervisor;
  final int totalSkus;
  final double complianceRate;
  final IconData icon;
  final Color accentColor;

  StoreSection({
    required this.name,
    required this.code,
    required this.supervisor,
    required this.totalSkus,
    required this.complianceRate,
    required this.icon,
    required this.accentColor,
  });
}

class SectionsScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenDrawer;

  const SectionsScreen({
    super.key,
    required this.state,
    required this.onOpenDrawer,
  });

  @override
  State<SectionsScreen> createState() => _SectionsScreenState();
}

class _SectionsScreenState extends State<SectionsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.state.loadStaffDisplayUpdates();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final onOpenDrawer = widget.onOpenDrawer;

    final displayUpdatesMap = state.staffDisplayUpdates;
    final rawDisplaySections = displayUpdatesMap?['sections'] is List
        ? displayUpdatesMap!['sections'] as List
        : (displayUpdatesMap?['store_department_sections'] is Map &&
                displayUpdatesMap!['store_department_sections']['sections'] is List
            ? displayUpdatesMap['store_department_sections']['sections'] as List
            : const []);

    final apiSections = state.staffDashboardData?.storeDepartmentSections.sections;
    final List<StoreSection> sections = [];

    if (rawDisplaySections.isNotEmpty) {
      for (final item in rawDisplaySections) {
        if (item is Map<String, dynamic>) {
          final name = item['name']?.toString() ?? 'Section';
          final score = (item['audit_score'] is num)
              ? (item['audit_score'] as num).toDouble()
              : (double.tryParse(item['audit_score']?.toString() ?? '0') ?? 0.0);
          final skus = (item['total_skus'] is int)
              ? item['total_skus'] as int
              : (int.tryParse(item['total_skus']?.toString() ?? '0') ?? 0);
          sections.add(StoreSection(
            name: name,
            code: item['section_id']?.toString() ?? '',
            supervisor: item['supervisor']?.toString() ?? 'Unassigned',
            totalSkus: skus,
            complianceRate: (score / 100.0).clamp(0.0, 1.0),
            icon: _getSectionIcon(name),
            accentColor: _getSectionColor(name),
          ));
        }
      }
    } else if (apiSections != null && apiSections.isNotEmpty) {
      for (final s in apiSections) {
        sections.add(StoreSection(
          name: s.name,
          code: s.sectionId,
          supervisor: s.supervisor,
          totalSkus: 0,
          complianceRate: (s.auditScore / 100.0).clamp(0.0, 1.0),
          icon: _getSectionIcon(s.name),
          accentColor: _getSectionColor(s.name),
        ));
      }
    }

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 26),
          onPressed: onOpenDrawer,
        ),
        title: Text(
          'Store Sections',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        centerTitle: false,
        actions: [
          NotificationBellButton(
            count: state.unreadNotifications,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NotificationsScreen(state: state),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primaryGreen,
        onRefresh: () => state.loadStaffDisplayUpdates(),
        child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Module 8: Daily Display Management Action Card
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0C5D37), Color(0xFF147A49)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0C5D37).withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'Module 8: Display Updates',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '10:00 AM Deadline',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFFDE68A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Upload photos of department displays and FEFO arrangements daily before 10:00 AM to avoid Arears.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.9),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryGreen,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => DisplayManagementScreen(state: state),
                        ),
                      );
                    },
                    child: Text(
                      'Open Display Management',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Text(
            'Store Department Sections',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 10),

          if (sections.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: Center(
                child: Text(
                  'No store sections available yet. Pull down to refresh.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),

          ...sections.map((s) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) => DisplayManagementScreen(state: state),
                    ),
                  );
                },
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: s.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(s.icon, color: s.accentColor, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  s.code,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Supervisor: ${s.supervisor} â€¢ ${s.totalSkus} SKUs',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${(s.complianceRate * 100).toInt()}%',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: s.complianceRate >= 0.9
                                ? AppColors.statSubmitted
                                : AppColors.statPending,
                          ),
                        ),
                        Text(
                          'Audit Score',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    ),
    ),
    );
  }

  IconData _getSectionIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('produce') || lower.contains('fruit')) return Icons.eco_rounded;
    if (lower.contains('dairy') || lower.contains('chilled')) return Icons.egg_alt_rounded;
    if (lower.contains('meat') || lower.contains('butcher')) return Icons.restaurant_rounded;
    if (lower.contains('bake') || lower.contains('bread')) return Icons.bakery_dining_rounded;
    if (lower.contains('frozen')) return Icons.ac_unit_rounded;
    if (lower.contains('beverag') || lower.contains('drink')) return Icons.local_drink_rounded;
    if (lower.contains('household')) return Icons.cleaning_services_rounded;
    if (lower.contains('care') || lower.contains('beauty')) return Icons.spa_rounded;
    return Icons.local_grocery_store_rounded;
  }

  Color _getSectionColor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('produce')) return const Color(0xFF16A34A);
    if (lower.contains('dairy')) return const Color(0xFF0284C7);
    if (lower.contains('meat')) return const Color(0xFFDC2626);
    if (lower.contains('bake')) return const Color(0xFFD97706);
    if (lower.contains('frozen')) return const Color(0xFF0EA5E9);
    if (lower.contains('beverag')) return const Color(0xFFEA580C);
    if (lower.contains('household')) return const Color(0xFF0D9488);
    if (lower.contains('care')) return const Color(0xFFDB2777);
    return const Color(0xFF7C3AED);
  }
}
