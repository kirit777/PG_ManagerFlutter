import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';
import 'package:pg_manager/features/rooms/widgets/bed_action_sheets.dart';
import 'package:pg_manager/features/rooms/widgets/bed_tile_card.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class RoomDetailScreen extends ConsumerWidget {
  const RoomDetailScreen({
    required this.roomId,
    super.key,
  });

  final String roomId;

  Future<void> _confirmRemoveRoom(
    BuildContext context,
    WidgetRef ref,
    PgRoom room, {
    required bool canPermanentDelete,
  }) async {
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove Room ${room.roomNumber}'),
        content: const Text(
          'Archive this room to preserve historical records, or permanently delete it if no tenants have occupied it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('archive'),
            child: const Text('Archive'),
          ),
          if (canPermanentDelete)
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop('delete'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(96, 42),
                backgroundColor: AppColors.error,
              ),
              child: const Text('Delete'),
            ),
        ],
      ),
    );

    if (action == null || !context.mounted) return;

    final failure = await ref
        .read(roomMutationControllerProvider)
        .archiveOrDeleteRoom(
          roomId: room.id,
          propertyId: room.propertyId,
          permanentDelete: action == 'delete',
        );

    if (!context.mounted) return;
    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    PgFeedback.showSuccess(
      context,
      action == 'delete'
          ? 'Room ${room.roomNumber} deleted.'
          : 'Room ${room.roomNumber} archived.',
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final item = ref.watch(roomWithBedsByIdProvider(roomId));
    final historyAsync = ref.watch(roomHistoryProvider(roomId));

    if (item == null) {
      return Scaffold(
        appBar: const PgAppBar(title: 'Room Details'),
        body: PgEmptyState(
          icon: Icons.bed_outlined,
          title: 'Room Not Found',
          message: 'This room may have been archived or removed.',
          actionLabel: 'Back to Rooms',
          onAction: () => context.pop(),
        ),
      );
    }

    final room = item.room;
    final canManage =
        user?.hasPermission(AppPermission.manageRoomsAndBeds) ?? false;
    final canDelete =
        user?.hasPermission(AppPermission.deleteRecords) ?? false;

    final allPropertyRooms = (ref.watch(roomsWithBedsProvider).valueOrNull ??
            const <RoomWithBeds>[])
        .where((r) => r.room.propertyId == room.propertyId)
        .toList();

    return Scaffold(
      appBar: PgAppBar(
        title: 'Room ${room.roomNumber}',
        actions: [
          if (canManage)
            IconButton(
              tooltip: 'Edit Room',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push(AppRoutes.editRoomPath(room.id)),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: colors.softPurple,
                          borderRadius: AppRadius.mdAll,
                        ),
                        child: Icon(
                          Icons.meeting_room_outlined,
                          color: colors.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Room ${room.roomNumber} • ${room.floorLabel}',
                              style: textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              room.configurationSummary,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      PgStatusBadge(
                        label: item.occupancyBadgeLabel,
                        tone: item.isFull
                            ? PgBadgeTone.success
                            : (item.isPartial
                                ? PgBadgeTone.warning
                                : PgBadgeTone.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Occupancy', style: textTheme.bodyMedium),
                      Text(
                        '${item.occupiedBeds} / ${item.totalBeds} Beds Occupied',
                        style: textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Base Monthly Rent', style: textTheme.bodyMedium),
                      Text(
                        '${AppFormatters.currency(room.monthlyRent)} / bed',
                        style: textTheme.titleSmall?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                  if (room.facilities.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: room.facilities
                          .map(
                            (f) => PgStatusBadge(
                              label: f,
                              tone: PgBadgeTone.neutral,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PgSectionHeader(
              title: 'Individual Beds (${item.totalBeds})',
              actionLabel: canManage ? '+ Add Bed' : null,
              onActionTap: canManage
                  ? () async {
                      final failure = await ref
                          .read(roomMutationControllerProvider)
                          .addBedToRoom(
                            roomId: room.id,
                            propertyId: room.propertyId,
                          );
                      if (!context.mounted) return;
                      if (failure != null) {
                        PgFeedback.showError(context, failure.message);
                      } else {
                        PgFeedback.showSuccess(
                          context,
                          'New bed added to Room ${room.roomNumber}.',
                        );
                      }
                    }
                  : null,
            ),
            const SizedBox(height: AppSpacing.xs),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: item.beds.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final bed = item.beds[index];
                return BedTileCard(
                  bed: bed,
                  canManage: canManage,
                  onEditPricingAndStatus: () => showEditBedBottomSheet(
                    context: context,
                    ref: ref,
                    bed: bed,
                  ),
                  onAssignTenant: () => showAssignTenantBottomSheet(
                    context: context,
                    ref: ref,
                    bed: bed,
                  ),
                  onTransferTenant: () => showTransferTenantBottomSheet(
                    context: context,
                    ref: ref,
                    sourceBed: bed,
                    propertyRooms: allPropertyRooms,
                  ),
                  onVacateBed: () async {
                    final failure = await ref
                        .read(roomMutationControllerProvider)
                        .vacateBed(
                          bedId: bed.id,
                          roomId: room.id,
                          propertyId: room.propertyId,
                        );
                    if (!context.mounted) return;
                    if (failure != null) {
                      PgFeedback.showError(context, failure.message);
                    } else {
                      PgFeedback.showSuccess(
                        context,
                        '${bed.bedNumber} is now available.',
                      );
                    }
                  },
                  onRemoveBed: () async {
                    final failure = await ref
                        .read(roomMutationControllerProvider)
                        .removeBedSafely(
                          bedId: bed.id,
                          roomId: room.id,
                          propertyId: room.propertyId,
                        );
                    if (!context.mounted) return;
                    if (failure != null) {
                      PgFeedback.showError(context, failure.message);
                    } else {
                      PgFeedback.showSuccess(
                        context,
                        '${bed.bedNumber} removed safely.',
                      );
                    }
                  },
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            const PgSectionHeader(title: 'Room & Bed History'),
            const SizedBox(height: AppSpacing.xs),
            historyAsync.when(
              loading: () => const PgLoadingState(),
              error: (_, __) => const SizedBox.shrink(),
              data: (history) {
                if (history.isEmpty) {
                  return const PgCard(
                    child: Text('No history entries recorded yet.'),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: history.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final entry = history[index];
                    return PgCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      showShadow: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  entry.title,
                                  style: textTheme.titleSmall,
                                ),
                              ),
                              Text(
                                AppFormatters.relativeDateTime(entry.createdAt),
                                style: textTheme.labelSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            entry.details,
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            if (canManage) ...[
              const SizedBox(height: AppSpacing.lg),
              PgSecondaryButton(
                label: 'Archive or Delete Room',
                icon: Icons.archive_outlined,
                foregroundColor: colors.error,
                onPressed: () => _confirmRemoveRoom(
                  context,
                  ref,
                  room,
                  canPermanentDelete: canDelete,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
