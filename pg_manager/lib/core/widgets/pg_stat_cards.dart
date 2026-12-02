import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/pg_badges.dart';

class PgHeroOccupancyCard extends StatelessWidget {
  const PgHeroOccupancyCard({
    required this.occupiedBeds,
    required this.totalBeds,
    super.key,
    this.title = 'Occupancy',
    this.onTap,
  });

  final int occupiedBeds;
  final int totalBeds;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final ratio = totalBeds <= 0 ? 0.0 : occupiedBeds / totalBeds;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.lgAll,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: AppRadius.lgAll,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    AppFormatters.percentage(ratio),
                    style: textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    '$occupiedBeds of $totalBeds Beds',
                    style: textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.bed_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PgMetricTile extends StatelessWidget {
  const PgMetricTile({
    required this.label,
    required this.value,
    required this.icon,
    this.tone = PgBadgeTone.success,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final PgBadgeTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final (Color tintBg, Color accentColor) = switch (tone) {
      PgBadgeTone.primary => (colors.softPurple, colors.primary),
      PgBadgeTone.success => (colors.successSoft, colors.success),
      PgBadgeTone.warning => (colors.warningSoft, colors.warning),
      PgBadgeTone.error => (colors.errorSoft, colors.error),
      PgBadgeTone.neutral => (colors.surface, colors.textPrimary),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.lgAll,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: tintBg,
          borderRadius: AppRadius.lgAll,
          border: Border.all(
            color: accentColor.withValues(alpha: 0.18),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadius.smAll,
              ),
              child: Icon(icon, size: 19, color: accentColor),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}