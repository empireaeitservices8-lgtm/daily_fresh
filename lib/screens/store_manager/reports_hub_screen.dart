import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/checklist_model.dart';
import '../../models/report_blueprint_data.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/gm_theme.dart';
import '../../widgets/notification_button.dart';
import '../staff/arears_report_screen.dart';
import '../staff/checklist_details_screen.dart';
import '../staff/checklist_screen.dart';
import '../staff/create_checklist_screen.dart';
import '../staff/display_management_screen.dart';
import '../notifications_screen.dart';
import '../staff/registers_screen.dart';

class ReportsHubScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback? onOpenDrawer;

  const ReportsHubScreen({
    super.key,
    required this.state,
    this.onOpenDrawer,
  });

  @override
  Widget build(BuildContext context) {
    final availableChecklists = ReportBlueprintData.getReportsForUser(
      department: state.currentUser.department,
      isStoreManager: state.isStoreManager,
      isGeneralManager: state.isGeneralManager,
    );

    return Scaffold(
      backgroundColor: GmColors.background,
      appBar: AppBar(
        backgroundColor: GmColors.primaryNavy,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            onOpenDrawer != null ? Icons.menu_rounded : Icons.arrow_back_rounded,
            color: Colors.white,
            size: 26,
          ),
          onPressed: () {
            if (onOpenDrawer != null) {
              onOpenDrawer!();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          'Operations Reports Hub',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_task_rounded, color: Colors.white, size: 22),
            tooltip: 'Create Checklist',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CreateChecklistScreen(state: state),
                ),
              );
            },
          ),
          NotificationBellButton(
            count: state.unreadNotifications,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => NotificationsScreen(state: state)),
              );
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Department Context Banner
            Container(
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
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.verified_user_rounded, color: AppColors.primaryGreen, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${state.currentUser.department} Desk',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Showing SOP reports authorized for ${state.currentUser.name} (${state.currentUser.employeeId})',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Section 1: Daily Checklists (Modules 1-7)
            _buildSectionHeader(
              title: 'Daily Checklist Reports (Modules 1–7)',
              subtitle: '1:00 PM next-day expiry rule • Department filtered',
              actionLabel: 'Open All (${availableChecklists.length})',
              onTapAction: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChecklistScreen(
                      state: state,
                      onOpenDrawer: onOpenDrawer ?? () {},
                      initialView: ChecklistScreenView.list,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: availableChecklists.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final schema = availableChecklists[index];
                return _buildModuleReportCard(
                  context: context,
                  code: schema.moduleCode,
                  title: schema.title,
                  subtitle: schema.description,
                  deadlineInfo: schema.cutOffDescription,
                  icon: schema.icon,
                  accentColor: schema.accentColor,
                  onTap: () {
                    final checklistItem = ChecklistItem(
                      id: 'mod-${schema.moduleCode.toLowerCase().replaceAll(' ', '-')}',
                      title: schema.title,
                      section: schema.department,
                      dueTime: '01:00 PM',
                      status: ChecklistStatus.pending,
                      description: schema.description,
                      subItems: schema.questions
                          .map((q) => ChecklistSubItem(
                                id: q.id,
                                title: q.question,
                                isCompleted: false,
                              ))
                          .toList(),
                    );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChecklistDetailsScreen(
                          item: checklistItem,
                          state: state,
                          onUpdated: () {},
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 24),

            // Section 2: Operational Photographic & Register Modules (8 & 9)
            Text(
              'Store Floor Upload Modules',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildUploadCard(
                    context: context,
                    code: 'Module 8',
                    title: 'Section Arrangement',
                    subtitle: 'FEFO display photos before 10:00 AM cutoff',
                    icon: Icons.storefront_rounded,
                    accentColor: const Color(0xFF0284C7),
                    statusText: state.sectionArrangementSubmittedToday ? 'Uploaded Today' : '10:00 AM Cutoff',
                    statusColor: state.sectionArrangementSubmittedToday ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DisplayManagementScreen(state: state),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildUploadCard(
                    context: context,
                    code: 'Module 9',
                    title: 'Sections Registers',
                    subtitle: '9 Operational Register logs (Wastage, FEFO, Stockout)',
                    icon: Icons.fact_check_rounded,
                    accentColor: const Color(0xFF7C3AED),
                    statusText: state.sectionRegistersUploadedToday ? 'Uploaded Today' : '9 Registers',
                    statusColor: const Color(0xFF7C3AED),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RegistersScreen(state: state),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Section 3: Arrears & Approval Desk
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFCA5A5).withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEE2E2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Arrears & Late Submissions (${state.arrearsCount})',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF991B1B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Reports expired past 1:00 PM cutoff require Admin Token approval to unlock.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            color: const Color(0xFFB91C1C),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ArearsReportScreen(state: state),
                        ),
                      );
                    },
                    child: Text(
                      'Review',
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.assignment_add),
        label: Text(
          'Create Checklist',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CreateChecklistScreen(state: state),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onTapAction,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: onTapAction,
          child: Text(
            actionLabel,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryGreen,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModuleReportCard({
    required BuildContext context,
    required String code,
    required String title,
    required String subtitle,
    required String deadlineInfo,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            code,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.schedule_rounded, size: 12, color: AppColors.textLight),
                        const SizedBox(width: 4),
                        Text(
                          deadlineInfo,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textLight, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadCard({
    required BuildContext context,
    required String code,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required String statusText,
    required Color statusColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: accentColor, size: 20),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      statusText,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
