import 'package:flutter/material.dart';
import '../theme/gm_theme.dart';

/// Shimmer placeholder container that creates an enterprise skeleton loading effect
class GmShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const GmShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
    this.margin,
  });

  @override
  State<GmShimmerBox> createState() => _GmShimmerBoxState();
}

class _GmShimmerBoxState extends State<GmShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.35, end: 0.85).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          margin: widget.margin,
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0).withValues(alpha: _animation.value),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Shimmer Loading Skeleton for General Manager Dashboard & Screens
class GmShimmerLoading extends StatelessWidget {
  const GmShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header skeleton
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  GmShimmerBox(width: 140, height: 18, borderRadius: 6),
                  SizedBox(height: 6),
                  GmShimmerBox(width: 90, height: 12, borderRadius: 4),
                ],
              ),
              const GmShimmerBox(width: 40, height: 40, borderRadius: 20),
            ],
          ),
          const SizedBox(height: 20),

          // KPI Metric Grid Skeleton (2x2)
          Row(
            children: const [
              Expanded(child: GmShimmerBox(width: double.infinity, height: 100, borderRadius: 12)),
              SizedBox(width: 12),
              Expanded(child: GmShimmerBox(width: double.infinity, height: 100, borderRadius: 12)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: const [
              Expanded(child: GmShimmerBox(width: double.infinity, height: 100, borderRadius: 12)),
              SizedBox(width: 12),
              Expanded(child: GmShimmerBox(width: double.infinity, height: 100, borderRadius: 12)),
            ],
          ),
          const SizedBox(height: 24),

          // Section Title Skeleton
          const GmShimmerBox(width: 160, height: 16, borderRadius: 4),
          const SizedBox(height: 12),

          // Big Card Skeleton
          const GmShimmerBox(width: double.infinity, height: 130, borderRadius: 14),
          const SizedBox(height: 20),

          // List Items Skeleton
          const GmShimmerBox(width: 180, height: 16, borderRadius: 4),
          const SizedBox(height: 12),
          const GmShimmerBox(width: double.infinity, height: 75, borderRadius: 12),
          const SizedBox(height: 10),
          const GmShimmerBox(width: double.infinity, height: 75, borderRadius: 12),
          const SizedBox(height: 10),
          const GmShimmerBox(width: double.infinity, height: 75, borderRadius: 12),
        ],
      ),
    );
  }
}

/// Explicit Corporate Error State View with Retry button
class GmErrorStateView extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;
  final IconData icon;

  const GmErrorStateView({
    super.key,
    this.title = 'Unable to Load Data',
    required this.message,
    required this.onRetry,
    this.icon = Icons.cloud_off_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: GmColors.statusErrorBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 36,
                color: GmColors.statusError,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GmTypography.sectionTitle.copyWith(
                fontSize: 18,
                color: GmColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GmTypography.bodyText.copyWith(
                fontSize: 13,
                color: GmColors.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18, color: Colors.white),
              label: const Text(
                'Retry Request',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: GmColors.primaryNavy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Explicit Empty State View
class GmEmptyStateView extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const GmEmptyStateView({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: GmColors.secondaryBlueLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 38,
                color: GmColors.secondaryBlue,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GmTypography.sectionTitle.copyWith(
                fontSize: 17,
                color: GmColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GmTypography.bodyText.copyWith(
                fontSize: 13,
                color: GmColors.textMuted,
                height: 1.4,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded, size: 18, color: GmColors.primaryNavy),
                label: Text(
                  actionLabel!,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: GmColors.primaryNavy,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: GmColors.primaryNavy, width: 1.5),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Executive Modern Stat Card conforming to #F5F7FB, #173B68, #2878D0 design
class GmStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? iconColor;
  final Color? iconBg;
  final String? badgeText;
  final Color? badgeColor;
  final Color? badgeBg;
  final VoidCallback? onTap;

  const GmStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.iconColor,
    this.iconBg,
    this.badgeText,
    this.badgeColor,
    this.badgeBg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = iconColor ?? GmColors.primaryNavy;
    final effectiveIconBg = iconBg ?? GmColors.secondaryBlueLight;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: GmColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: GmColors.borderSubtle, width: 1),
          boxShadow: GmColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: effectiveIconBg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 20, color: effectiveIconColor),
                ),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeBg ?? GmColors.statusSuccessBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText!,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: badgeColor ?? GmColors.statusSuccess,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: GmColors.textDark,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GmTypography.caption.copyWith(
                color: GmColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Executive Section Header
class GmSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionText;
  final VoidCallback? onAction;

  const GmSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GmTypography.sectionTitle,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: GmTypography.caption,
                ),
              ],
            ],
          ),
          if (actionText != null && onAction != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionText!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: GmColors.secondaryBlue,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

