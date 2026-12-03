import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/locations/providers/location_provider.dart';
import 'package:pg_manager/features/locations/widgets/pg_location_card.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class LocationsListScreen extends ConsumerStatefulWidget {
  const LocationsListScreen({super.key});

  @override
  ConsumerState<LocationsListScreen> createState() =>
      _LocationsListScreenState();
}

class _LocationsListScreenState extends ConsumerState<LocationsListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(locationSearchQueryProvider.notifier).state = '';
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final canManageLocations =
        user?.hasPermission(AppPermission.manageLocations) ?? false;

    final allLocationsAsync = ref.watch(locationsWithStatsProvider);
    final filteredAsync = ref.watch(filteredLocationsProvider);
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);

    final allItems = allLocationsAsync.valueOrNull ?? const [];
    final totalBeds = allItems.fold<int>(0, (sum, e) => sum + e.totalBeds);
    final occupiedBeds =
        allItems.fold<int>(0, (sum, e) => sum + e.occupiedBeds);

    return Scaffold(
      appBar: PgAppBar(title: context.tr('pg_locations')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Column(
                children: [
                  PgSearchField(
                    controller: _searchController,
                    hintText: 'Search location...',
                    onChanged: (value) {
                      ref.read(locationSearchQueryProvider.notifier).state =
                          value;
                    },
                  ),
                  if (allItems.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${allItems.length} ${allItems.length == 1 ? 'Building' : 'Buildings'}',
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        Text(
                          '$occupiedBeds / $totalBeds Beds (${AppFormatters.percentage(totalBeds == 0 ? 0 : occupiedBeds / totalBeds)})',
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: filteredAsync.when(
                loading: () =>
                    const PgLoadingState(message: 'Loading PG locations...'),
                error: (error, _) => PgErrorState(
                  message: error.toString().replaceFirst('Exception: ', ''),
                  onRetry: () => ref.invalidate(locationsWithStatsProvider),
                ),
                data: (items) {
                  if (allItems.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.apartment_rounded,
                      title: 'No PG Locations Yet',
                      message:
                          'Add your first PG or hostel building to manage rooms, beds, tenants, and finances.',
                      actionLabel: canManageLocations ? '+ Add Location' : null,
                      onAction: canManageLocations
                          ? () => context.push(AppRoutes.addLocation)
                          : null,
                    );
                  }

                  if (items.isEmpty) {
                    return const PgEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Locations',
                      message:
                          'No PG buildings matched your search query. Try another name or city.',
                    );
                  }

                  return RefreshIndicator(
                    color: colors.primary,
                    onRefresh: () async {
                      ref.invalidate(locationsWithStatsProvider);
                      await ref.read(locationsWithStatsProvider.future);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xxs,
                        AppSpacing.md,
                        AppSpacing.xl,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return PgLocationCard(
                          stats: item,
                          isActiveFilter:
                              selectedPropertyId == item.property.id,
                          onTap: () => context.push(
                            AppRoutes.locationDetailPath(item.property.id),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            if (canManageLocations && allItems.isNotEmpty)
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
                  label: '+ Add Location',
                  onPressed: () => context.push(AppRoutes.addLocation),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
