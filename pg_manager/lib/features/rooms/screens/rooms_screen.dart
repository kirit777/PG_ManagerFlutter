import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';
import 'package:pg_manager/features/rooms/widgets/bed_action_sheets.dart';
import 'package:pg_manager/features/rooms/widgets/bed_tile_card.dart';
import 'package:pg_manager/features/rooms/widgets/room_card.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class RoomsScreen extends ConsumerWidget {
  const RoomsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final user = ref.watch(currentUserProvider);
    final canManageRooms =
        user?.hasPermission(AppPermission.manageRoomsAndBeds) ?? false;

    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
    final activeTab = ref.watch(roomsViewTabProvider);
    final activeFilter = ref.watch(roomOccupancyFilterProvider);

    final allRoomsAsync = ref.watch(roomsWithBedsProvider);
    final filteredRoomsAsync = ref.watch(filteredRoomsProvider);

    final allRooms = allRoomsAsync.valueOrNull ?? const <RoomWithBeds>[];
    final occupiedRoomCount =
        allRooms.where((r) => r.occupiedBeds > 0).length;
    final availableRoomCount =
        allRooms.where((r) => r.hasAvailableBed).length;

    final propertyNames = <String, String>{
      for (final p in properties) p.id: p.name,
    };

    return Scaffold(
      appBar: const PgAppBar(
        title: 'Rooms & Beds',
        showBackButton: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xxs,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PropertySelectorCard(
                    properties: properties,
                    selectedPropertyId: selectedPropertyId,
                    onSelected: (id) {
                      ref
                          .read(selectedPropertyIdProvider.notifier)
                          .selectProperty(id);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _RoomsSegmentedSwitch(
                    selectedTab: activeTab,
                    onChanged: (tab) {
                      ref.read(roomsViewTabProvider.notifier).state = tab;
                    },
                  ),
                  if (activeTab == RoomsViewTab.rooms) ...[
                    const SizedBox(height: AppSpacing.sm),
                    PgFilterChipGroup<RoomOccupancyFilter>(
                      options: [
                        PgFilterOption(
                          value: RoomOccupancyFilter.all,
                          label: 'All',
                          count: allRooms.length,
                        ),
                        PgFilterOption(
                          value: RoomOccupancyFilter.occupied,
                          label: 'Occupied',
                          count: occupiedRoomCount,
                        ),
                        PgFilterOption(
                          value: RoomOccupancyFilter.available,
                          label: 'Available',
                          count: availableRoomCount,
                        ),
                      ],
                      selectedValue: activeFilter,
                      onSelected: (val) {
                        ref.read(roomOccupancyFilterProvider.notifier).state =
                            val;
                      },
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: filteredRoomsAsync.when(
                loading: () =>
                    const PgLoadingState(message: 'Loading rooms and beds...'),
                error: (error, _) => PgErrorState(
                  message: error.toString().replaceFirst('Exception: ', ''),
                  onRetry: () => ref.invalidate(roomsWithBedsProvider),
                ),
                data: (filteredRooms) {
                  if (properties.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.apartment_rounded,
                      title: 'Add a PG Location First',
                      message:
                          'Create a PG building before adding rooms and configuring individual beds.',
                      actionLabel: 'Go to PG Locations',
                      onAction: () => context.push(AppRoutes.locations),
                    );
                  }

                  if (allRooms.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.bed_outlined,
                      title: 'No Rooms Configured Yet',
                      message:
                          'Add your first room with Single, Double, Triple, AC/Non-AC sharing and automatic bed setup.',
                      actionLabel: canManageRooms ? '+ Add Room' : null,
                      onAction: canManageRooms
                          ? () => context.push(AppRoutes.addRoom)
                          : null,
                    );
                  }

                  return switch (activeTab) {
                    RoomsViewTab.rooms => _RoomsListView(
                        items: filteredRooms,
                        propertyNames:
                            selectedPropertyId == null ? propertyNames : null,
                        onRefresh: () async {
                          ref.invalidate(roomsWithBedsProvider);
                          await ref.read(roomsWithBedsProvider.future);
                        },
                      ),
                    RoomsViewTab.beds => _AllBedsListView(
                        rooms: allRooms,
                        canManage: canManageRooms,
                      ),
                    RoomsViewTab.types => _RoomTypesBreakdownView(
                        rooms: allRooms,
                      ),
                  };
                },
              ),
            ),
            if (canManageRooms && properties.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: PgPrimaryButton(
                  label: '+ Add Room',
                  onPressed: () => context.push(AppRoutes.addRoom),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoomsSegmentedSwitch extends StatelessWidget {
  const _RoomsSegmentedSwitch({
    required this.selectedTab,
    required this.onChanged,
  });

  final RoomsViewTab selectedTab;
  final ValueChanged<RoomsViewTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: RoomsViewTab.values.map((tab) {
          final isSelected = tab == selectedTab;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(tab),
              borderRadius: AppRadius.pillAll,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? colors.primary : Colors.transparent,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  tab.label,
                  textAlign: TextAlign.center,
                  style: textTheme.labelMedium?.copyWith(
                    color: isSelected ? Colors.white : colors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RoomsListView extends StatelessWidget {
  const _RoomsListView({
    required this.items,
    required this.onRefresh,
    this.propertyNames,
  });

  final List<RoomWithBeds> items;
  final Future<void> Function() onRefresh;
  final Map<String, String>? propertyNames;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (items.isEmpty) {
      return const PgEmptyState(
        icon: Icons.filter_list_off_rounded,
        title: 'No Matching Rooms',
        message: 'Switch the filter above to view all rooms in this PG.',
      );
    }

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xxs,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final item = items[index];
          return RoomCard(
            item: item,
            propertyName: propertyNames?[item.room.propertyId],
            onTap: () => context.push(
              AppRoutes.roomDetailPath(item.room.id),
            ),
          );
        },
      ),
    );
  }
}

class _AllBedsListView extends ConsumerWidget {
  const _AllBedsListView({
    required this.rooms,
    required this.canManage,
  });

  final List<RoomWithBeds> rooms;
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allBeds = <PgBed>[
      for (final r in rooms) ...r.beds,
    ];

    if (allBeds.isEmpty) {
      return const PgEmptyState(
        icon: Icons.bed_outlined,
        title: 'No Beds Configured',
        message: 'Open a room to add individual beds.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xxs,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      itemCount: allBeds.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (context, index) {
        final bed = allBeds[index];
        final samePropertyRooms = rooms
            .where((r) => r.room.propertyId == bed.propertyId)
            .toList();

        return BedTileCard(
          bed: bed,
          canManage: canManage,
          showRoomNumber: true,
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
            propertyRooms: samePropertyRooms,
          ),
          onVacateBed: () async {
            final failure = await ref
                .read(roomMutationControllerProvider)
                .vacateBed(
                  bedId: bed.id,
                  roomId: bed.roomId,
                  propertyId: bed.propertyId,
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
                  roomId: bed.roomId,
                  propertyId: bed.propertyId,
                );
            if (!context.mounted) return;
            if (failure != null) {
              PgFeedback.showError(context, failure.message);
            } else {
              PgFeedback.showSuccess(context, '${bed.bedNumber} removed.');
            }
          },
        );
      },
    );
  }
}

class _RoomTypesBreakdownView extends StatelessWidget {
  const _RoomTypesBreakdownView({required this.rooms});

  final List<RoomWithBeds> rooms;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final grouped = <String, List<RoomWithBeds>>{};
    for (final item in rooms) {
      final key = item.room.configurationSummary;
      grouped.putIfAbsent(key, () => <RoomWithBeds>[]).add(item);
    }

    final entries = grouped.entries.toList();

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xxs,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final list = entry.value;
        final totalBeds = list.fold<int>(0, (s, r) => s + r.totalBeds);
        final occupiedBeds = list.fold<int>(0, (s, r) => s + r.occupiedBeds);
        final avgRent = list.isEmpty
            ? 0.0
            : list.fold<double>(0, (s, r) => s + r.room.monthlyRent) /
                list.length;

        return PgCard(
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.softPurple,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(
                  Icons.category_outlined,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${list.length} ${list.length == 1 ? 'Room' : 'Rooms'} • $occupiedBeds / $totalBeds Beds Occupied',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${AppFormatters.currency(avgRent)}/mo',
                style: textTheme.titleSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
