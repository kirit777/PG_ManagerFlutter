import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/features/services/providers/complaint_provider.dart';
import 'package:pg_manager/features/services/widgets/complaint_card.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class ServicesListScreen extends ConsumerStatefulWidget {
  const ServicesListScreen({super.key});

  @override
  ConsumerState<ServicesListScreen> createState() => _ServicesListScreenState();
}

class _ServicesListScreenState extends ConsumerState<ServicesListScreen> {
  final TextEditingController _searchController = TextEditingController();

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
    final canManage =
        user?.hasPermission(AppPermission.manageComplaints) ?? false;

    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
    final activeTab = ref.watch(complaintListTabProvider);
    final summary = ref.watch(maintenanceSummaryProvider);

    final allComplaintsAsync = ref.watch(complaintsProvider);
    final filteredAsync = ref.watch(filteredComplaintsProvider);
    final allItems = allComplaintsAsync.valueOrNull ?? const <PgComplaint>[];

    return Scaffold(
      appBar: PgAppBar(title: context.tr('services_complaints')),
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
                  PgFilterChipGroup<ComplaintListTab>(
                    options: [
                      PgFilterOption(
                        value: ComplaintListTab.open,
                        label: 'Open',
                        count: summary.openCount,
                      ),
                      PgFilterOption(
                        value: ComplaintListTab.inProgress,
                        label: 'In Progress',
                        count: summary.inProgressCount,
                      ),
                      PgFilterOption(
                        value: ComplaintListTab.resolved,
                        label: 'Resolved',
                        count: summary.resolvedCount,
                      ),
                      PgFilterOption(
                        value: ComplaintListTab.all,
                        label: 'All',
                        count: allItems.length,
                      ),
                    ],
                    selectedValue: activeTab,
                    onSelected: (val) =>
                        ref.read(complaintListTabProvider.notifier).state = val,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  PgSearchField(
                    controller: _searchController,
                    hintText: 'Search issue, room, or category...',
                    onChanged: (val) => ref
                        .read(complaintSearchQueryProvider.notifier)
                        .state = val,
                  ),
                  if (allItems.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Urgent Open: ${summary.urgentCount}',
                          style: textTheme.labelSmall?.copyWith(
                            color: summary.urgentCount > 0
                                ? colors.error
                                : colors.textSecondary,
                          ),
                        ),
                        Text(
                          'Total Repair Cost: ${AppFormatters.currency(summary.totalRepairCost)}',
                          style: textTheme.labelSmall?.copyWith(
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
                loading: () => const PgLoadingState(
                  message: 'Loading maintenance tickets...',
                ),
                error: (e, _) => PgErrorState(
                  message: e.toString().replaceFirst('Exception: ', ''),
                  onRetry: () => ref.invalidate(complaintsProvider),
                ),
                data: (items) {
                  if (properties.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.apartment_rounded,
                      title: 'Add a PG Location First',
                      message:
                          'Create a PG location before logging maintenance complaints.',
                      actionLabel: 'Go to PG Locations',
                      onAction: () => context.push(AppRoutes.locations),
                    );
                  }

                  if (allItems.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.build_circle_outlined,
                      title: 'No Service Requests Yet',
                      message:
                          'Log plumbing, electrical, AC, cleaning, or repair tickets and assign them to your staff.',
                      actionLabel: canManage ? '+ Raise Service' : null,
                      onAction: canManage
                          ? () => context.push(AppRoutes.addService)
                          : null,
                    );
                  }

                  if (items.isEmpty) {
                    return const PgEmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'No Tickets in This Tab',
                      message:
                          'Switch status tabs above to view open, in-progress, or resolved maintenance tickets.',
                    );
                  }

                  return RefreshIndicator(
                    color: colors.primary,
                    onRefresh: () async {
                      ref.invalidate(complaintsProvider);
                      await ref.read(complaintsProvider.future);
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
                        final complaint = items[index];
                        return ComplaintCard(
                          complaint: complaint,
                          onTap: () => context.push(
                            AppRoutes.serviceDetailPath(complaint.id),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            if (canManage && properties.isNotEmpty)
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
                  label: '+ Raise Service',
                  onPressed: () => context.push(AppRoutes.addService),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
