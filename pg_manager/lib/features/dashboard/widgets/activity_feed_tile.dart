import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';

class ActivityFeedTile extends StatelessWidget {
  const ActivityFeedTile({
    required this.activity,
    super.key,
  });

  final ActivityLog activity;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final (IconData icon, Color iconBg, Color iconColor) =
        switch (activity.type) {
      ActivityType.rentCollected => (
          Icons.check_circle_outline_rounded,
          colors.successSoft,
          colors.success,
        ),
      ActivityType.tenantCheckedIn => (
          Icons.person_add_alt_1_outlined,
          colors.softPurple,
          colors.primary,
        ),
      ActivityType.tenantCheckedOut => (
          Icons.logout_rounded,
          colors.warningSoft,
          colors.warning,
        ),
      ActivityType.complaintRaised => (
          Icons.build_circle_outlined,
          colors.errorSoft,
          colors.error,
        ),
      ActivityType.complaintResolved => (
          Icons.task_alt_rounded,
          colors.successSoft,
          colors.success,
        ),
      ActivityType.expenseAdded || ActivityType.salaryPaid => (
          Icons.receipt_long_outlined,
          colors.warningSoft,
          colors.warning,
        ),
      ActivityType.locationUpdated => (
          Icons.apartment_rounded,
          colors.softPurple,
          colors.primary,
        ),
    };

    final subtitleParts = <String>[
      if (activity.subtitle.isNotEmpty) activity.subtitle,
      if (activity.amount != null) AppFormatters.currency(activity.amount!),
    ];

    return PgCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      showShadow: false,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: AppRadius.smAll,
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.isEmpty
                      ? activity.propertyName
                      : subtitleParts.join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            AppFormatters.relativeDateTime(activity.createdAt),
            style: textTheme.labelSmall?.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
