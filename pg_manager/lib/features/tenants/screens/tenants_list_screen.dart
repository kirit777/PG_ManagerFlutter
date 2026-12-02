import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/features/tenants/providers/tenant_provider.dart';
import 'package:pg_manager/features/tenants/widgets/tenant_card.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class TenantsListScreen extends ConsumerStatefulWidget {
  const TenantsListScreen({super.key});

  @override
  ConsumerState<TenantsListScreen> createState() => _TenantsListScreenState();
}

class _TenantsListScreenState extends ConsumerState<TenantsListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final user = ref.watch(currentUserProvider);
    final canManageTenants =
        user?.hasPermission(AppPermission.manageTenants) ?? false;

    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
    final activeFilter = ref.watch(tenantListFilterProvider);

    final allTenantsAsync = ref.watch(tenantsProvider);
    final filteredTenantsAsync = ref.watch(filteredTenantsProvider);

    final allTenants = allTenantsAsync.valueOrNull ?? const <PgTenant>[];
    final activeCount =
        allTenants.where((t) => t.status == TenantStatus.active).length;
    final checkedOutCount =
        allTenants.where((t) => t.status == TenantStatus.checkedOut).length;

    return Scaffold(
      appBar: const PgAppBar(
        title: 'Tenants',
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
                  PgSearchField(
                    controller: _searchController,
                    hintText: 'Search name, mobile, or room...',
                    onChanged: (value) {
                      ref.read(tenantSearchQueryProvider.notifier).state = value;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  PgFilterChipGroup<TenantListFilter>(
                    options: [
                      PgFilterOption(
                        value: TenantListFilter.all,
                        label: 'All',
                        count: allTenants.length,
                      ),
                      PgFilterOption(
                        value: TenantListFilter.active,
                        label: 'Active',
                        count: activeCount,
                      ),
                      PgFilterOption(
                        value: TenantListFilter.checkedOut,
                        label: 'Checked Out',
                        count: checkedOutCount,
                      ),
                    ],
                    selectedValue: activeFilter,
                    onSelected: (val) {
                      ref.read(tenantListFilterProvider.notifier).state = val;
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: filteredTenantsAsync.when(
                loading: () =>
                    const PgLoadingState(message: 'Loading tenants...'),
                error: (error, _) => PgErrorState(
                  message: error.toString().replaceFirst('Exception: ', ''),
                  onRetry: () => ref.invalidate(tenantsProvider),
                ),
                data: (items) {
                  if (properties.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.apartment_rounded,
                      title: 'Add a PG Location First',
                      message:
                          'Create a PG location and rooms before checking in tenants.',
                      actionLabel: 'Go to PG Locations',
                      onAction: () => context.push(AppRoutes.locations),
                    );
                  }

                  if (allTenants.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.people_outline_rounded,
                      title: 'No Tenants Registered Yet',
                      message:
                          'Check in your first tenant with KYC documents, emergency contact, and automatic bed assignment.',
                      actionLabel: canManageTenants ? '+ Add Tenant' : null,
                      onAction: canManageTenants
                          ? () => context.push(AppRoutes.addTenant)
                          : null,
                    );
                  }

                  if (items.isEmpty) {
                    return const PgEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Tenants',
                      message:
                          'Try clearing your search or switching the status filter above.',
                    );
                  }

                  return RefreshIndicator(
                    color: colors.primary,
                    onRefresh: () async {
                      ref.invalidate(tenantsProvider);
                      await ref.read(tenantsProvider.future);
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
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final tenant = items[index];
                        return TenantCard(
                          tenant: tenant,
                          showPropertyName: selectedPropertyId == null,
                          onTap: () => context.push(
                            AppRoutes.tenantDetailPath(tenant.id),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            if (canManageTenants && properties.isNotEmpty)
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
                  label: '+ Add Tenant',
                  onPressed: () => context.push(AppRoutes.addTenant),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
