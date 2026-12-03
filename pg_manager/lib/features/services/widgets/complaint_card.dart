import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';

class ComplaintCard extends StatelessWidget {
  const ComplaintCard({
    required this.complaint,
    required this.onTap,
    super.key,
  });

  final PgComplaint complaint;
  final VoidCallback onTap;

  static IconData iconForCategory(ComplaintCategory category) {
    return switch (category) {
      ComplaintCategory.acNotWorking => Icons.ac_unit_rounded,
      ComplaintCategory.waterLeakage => Icons.water_damage_outlined,
      ComplaintCategory.plumbing => Icons.plumbing_rounded,
      ComplaintCategory.electricity => Icons.bolt_rounded,
      ComplaintCategory.fanOrLight => Icons.lightbulb_outline_rounded,
      ComplaintCategory.cleaning => Icons.cleaning_services_outlined,
      ComplaintCategory.internet => Icons.wifi_off_rounded,
      ComplaintCategory.furnitureRepair => Icons.chair_outlined,
      ComplaintCategory.pestControl => Icons.pest_control_outlined,
      ComplaintCategory.generalMaintenance => Icons.build_circle_outlined,
      ComplaintCategory.other => Icons.miscellaneous_services_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final priorityTone = switch (complaint.priority) {
      ComplaintPriority.urgent || ComplaintPriority.high => PgBadgeTone.error,
      ComplaintPriority.medium => PgBadgeTone.warning,
      ComplaintPriority.low => PgBadgeTone.primary,
    };

    return PgCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.softPurple,
              borderRadius: AppRadius.mdAll,
            ),
            child: Icon(
              iconForCategory(complaint.category),
              color: colors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        complaint.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    PgStatusBadge(
                      label: complaint.priority.label,
                      tone: priorityTone,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  complaint.locationSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppFormatters.relativeDateTime(complaint.createdAt),
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    if (complaint.assignedEmployeeName != null)
                      Text(
                        'Assigned: ${complaint.assignedEmployeeName}',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
