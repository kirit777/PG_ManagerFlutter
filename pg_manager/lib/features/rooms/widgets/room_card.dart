import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';

class RoomCard extends StatelessWidget {
  const RoomCard({
    required this.item,
    required this.onTap,
    super.key,
    this.propertyName,
  });

  final RoomWithBeds item;
  final VoidCallback onTap;
  final String? propertyName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final room = item.room;

    final badgeTone = item.isFull
        ? PgBadgeTone.success
        : (item.isPartial ? PgBadgeTone.warning : PgBadgeTone.primary);

    return PgCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.softPurple,
              borderRadius: AppRadius.mdAll,
            ),
            child: Icon(
              Icons.bed_outlined,
              color: colors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Room ${room.roomNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.occupiedBeds} / ${item.totalBeds} Occupied • ${AppFormatters.currency(room.monthlyRent)}/mo',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  propertyName != null
                      ? '$propertyName • ${room.configurationSummary}'
                      : '${room.floorLabel} • ${room.configurationSummary}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          PgStatusBadge(
            label: item.occupancyBadgeLabel,
            tone: badgeTone,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Icon(
            Icons.chevron_right_rounded,
            color: colors.textSecondary,
            size: 20,
          ),
        ],
      ),
    );
  }
}
