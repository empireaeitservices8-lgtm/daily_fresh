import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/task_model.dart';
import '../theme/app_theme.dart';

class PriorityBadge extends StatelessWidget {
  final TaskPriority priority;

  const PriorityBadge({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    Color textColor;
    Color bgColor;
    String label;

    switch (priority) {
      case TaskPriority.high:
        label = 'High';
        textColor = AppColors.priorityHighText;
        bgColor = AppColors.priorityHighBg;
        break;
      case TaskPriority.medium:
        label = 'Medium';
        textColor = AppColors.priorityMedText;
        bgColor = AppColors.priorityMedBg;
        break;
      case TaskPriority.low:
        label = 'Low';
        textColor = AppColors.priorityLowText;
        bgColor = AppColors.priorityLowBg;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final TaskStatus status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color textColor;
    Color bgColor;
    String label;

    switch (status) {
      case TaskStatus.pending:
        label = 'Pending';
        textColor = const Color(0xFFD97706);
        bgColor = const Color(0xFFFEF3C7);
        break;
      case TaskStatus.inProgress:
        label = 'In Progress';
        textColor = const Color(0xFF2563EB);
        bgColor = const Color(0xFFEFF6FF);
        break;
      case TaskStatus.completed:
      case TaskStatus.submitted:
        label = 'Completed';
        textColor = AppColors.statusCompletedText;
        bgColor = AppColors.statusCompletedBg;
        break;
      case TaskStatus.overdue:
        label = 'Overdue';
        textColor = const Color(0xFFDC2626);
        bgColor = const Color(0xFFFEE2E2);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

class ExecutionLevelBadge extends StatelessWidget {
  final String level;

  const ExecutionLevelBadge({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    Color textColor;
    Color bgColor;

    final normalized = level.toLowerCase();
    if (normalized.contains('high')) {
      textColor = const Color(0xFF7C3AED);
      bgColor = const Color(0xFFF3E8FF);
    } else if (normalized.contains('mid')) {
      textColor = const Color(0xFF0D9488);
      bgColor = const Color(0xFFCCFBF1);
    } else {
      textColor = const Color(0xFF0284C7);
      bgColor = const Color(0xFFE0F2FE);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        level,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
