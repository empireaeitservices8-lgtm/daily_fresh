import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Corporate Executive Theme for StoreAutoPilot & GM/SM Flow
/// Strict compliance with Master Prompt UI/UX specifications:
/// Background: #F5F7FB
/// Primary: #173B68 (Navy Blue)
/// Secondary: #2878D0 (Executive Blue)
/// Surface: #FFFFFF
/// Success: #16A36A
/// Warning: #F3A53B
/// Error: #E65353
class GmColors {
  // Primary Palette
  static const Color background = Color(0xFFF5F7FB);
  static const Color primaryNavy = Color(0xFF173B68);
  static const Color primaryNavyDark = Color(0xFF0F2644);
  static const Color primaryNavyLight = Color(0xFF22518C);
  static const Color secondaryBlue = Color(0xFF2878D0);
  static const Color secondaryBlueLight = Color(0xFFE8F1FC);

  // Surface & Borders
  static const Color surfaceCard = Colors.white;
  static const Color surface = Colors.white;
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color borderDivider = Color(0xFFF1F5F9);

  // Typography
  static const Color textDark = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);

  // Status & KPI Badges (Master Prompt Specified)
  static const Color statusSuccess = Color(0xFF16A36A);
  static const Color statusSuccessBg = Color(0xFFDCFCE7);

  static const Color statusWarning = Color(0xFFF3A53B);
  static const Color statusWarningBg = Color(0xFFFEF3C7);

  static const Color statusError = Color(0xFFE65353);
  static const Color statusErrorBg = Color(0xFFFEE2E2);

  static const Color statusInfo = Color(0xFF0284C7);
  static const Color statusInfoBg = Color(0xFFE0F2FE);

  // Subtle Corporate Shadows
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ];

  static List<BoxShadow> get elevatedShadow => [
        BoxShadow(
          color: const Color(0xFF173B68).withValues(alpha: 0.12),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
}

typedef SmColors = GmColors;
typedef StoreAutoPilotColors = GmColors;

class GmTypography {
  static TextStyle headerTitle = GoogleFonts.plusJakartaSans(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    color: GmColors.textDark,
    letterSpacing: -0.3,
  );

  static TextStyle sectionTitle = GoogleFonts.plusJakartaSans(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: GmColors.textDark,
    letterSpacing: -0.2,
  );

  static TextStyle cardTitle = GoogleFonts.plusJakartaSans(
    fontSize: 14.5,
    fontWeight: FontWeight.w700,
    color: GmColors.textDark,
  );

  static TextStyle bodyText = GoogleFonts.plusJakartaSans(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: GmColors.textMuted,
  );

  static TextStyle caption = GoogleFonts.plusJakartaSans(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: GmColors.textLight,
  );
}
