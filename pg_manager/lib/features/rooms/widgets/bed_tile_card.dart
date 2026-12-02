import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';

class BedTileCard extends StatelessWidget {
  const BedTileCard({
    required this.bed,
    required this.canManage,
    required this.onEditPricingAndStatus,
    required this.onAssignTenant,
    required this.onTransferTenant,
    required this.onVacateBed,
    required this.onRemoveBed,
    super.key,
    this.showRoomNumber = false,
  });

  final PgBed bed;
  final bool canManage;
  final VoidCallback onEditPricingAndStatus;
  final VoidCallback onAssignTenant;
  final VoidCallback onTransferTenant;
  final VoidCallback onVacateBed;
  final VoidCallback onRemoveBed;
  final bool showRoomNumber;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final (PgBadgeTone tone, IconData icon) = switch (bed.status) {
      BedStatus.available => (PgBadgeTone.primary, Icons.bed_outlined),
      BedStatus.occupied => (PgBadgeTone.success, Icons.person_rounded),
      BedStatus.reserved => (PgBadgeTone.warning, Icons.bookmark_outline_rounded),
      BedStatus.maintenance => (PgBadgeTone.error, Icons.build_outlined),
    };

    final titleText = showRoomNumber
        ? 'Room ${bed.roomNumber} • ${bed.bedNumber}'
        : bed.bedNumber;

    return PgCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.softPurple,
              borderRadius: AppRadius.smAll,
            ),
            child: Icon(icon, size: 20, color: colors.primary),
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
                        titleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    PgStatusBadge(label: bed.status.label, tone: tone),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  bed.isOccupied
                      ? '${bed.tenantName ?? 'Active Tenant'} • ${AppFormatters.currency(bed.monthlyRent)}/mo'
                      : '${AppFormatters.currency(bed.monthlyRent)} / month',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: bed.isOccupied
                        ? colors.textPrimary
                        : colors.textSecondary,
                    fontWeight:
                        bed.isOccupied ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          if (canManage)
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert_rounded,
                size: 20,
                color: colors.textSecondary,
              ),
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    onEditPricingAndStatus();
                  case 'assign':
                    onAssignTenant();
                  case 'transfer':
                    onTransferTenant();
                  case 'vacate':
                    onVacateBed();
                  case 'remove':
                    onRemoveBed();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem<String>(
                  value: 'edit',
                  child: Text('Change Rent / Status'),
                ),
                if (!bed.isOccupied)
                  const PopupMenuItem<String>(
                    value: 'assign',
                    child: Text('Assign Tenant'),
                  ),
                if (bed.isOccupied) ...[
                  const PopupMenuItem<String>(
                    value: 'transfer',
                    child: Text('Transfer Tenant'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'vacate',
                    child: Text('Check Out / Vacate'),
                  ),
                ],
                if (!bed.isProtectedFromDeletion)
                  const PopupMenuItem<String>(
                    value: 'remove',
                    child: Text('Remove Bed'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
