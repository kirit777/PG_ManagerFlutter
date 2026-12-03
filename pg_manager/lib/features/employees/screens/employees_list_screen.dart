import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/features/employees/providers/employee_provider.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class EmployeesListScreen extends ConsumerStatefulWidget {
  const EmployeesListScreen({super.key});

  @override
  ConsumerState<EmployeesListScreen> createState() =>
      _EmployeesListScreenState();
}

class _EmployeesListScreenState extends ConsumerState<EmployeesListScreen> {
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
        user?.hasPermission(AppPermission.manageEmployeesAndSalaries) ?? false;

    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
    final activeRole = ref.watch(employeeRoleFilterProvider);

    final allEmployeesAsync = ref.watch(employeesProvider);
    final filteredAsync = ref.watch(filteredEmployeesProvider);
    final allItems = allEmployeesAsync.valueOrNull ?? const <PgEmployee>[];

    final monthlyPayroll = allItems
        .where((e) => e.isActive)
        .fold<double>(0, (sum, e) => sum + e.monthlySalary);

    return Scaffold(
      appBar: PgAppBar(title: context.tr('employees')),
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
                  PgFilterChipGroup<EmployeeRole?>(
                    options: [
                      PgFilterOption<EmployeeRole?>(
                        value: null,
                        label: 'All',
                        count: allItems.length,
                      ),
                      const PgFilterOption<EmployeeRole?>(
                        value: EmployeeRole.watchman,
                        label: 'Watchman',
                      ),
                      const PgFilterOption<EmployeeRole?>(
                        value: EmployeeRole.cleaner,
                        label: 'Cleaner',
                      ),
                      const PgFilterOption<EmployeeRole?>(
                        value: EmployeeRole.cook,
                        label: 'Cook',
                      ),
                      const PgFilterOption<EmployeeRole?>(
                        value: EmployeeRole.manager,
                        label: 'Manager',
                      ),
                      const PgFilterOption<EmployeeRole?>(
                        value: EmployeeRole.maintenance,
                        label: 'Maintenance',
                      ),
                    ],
                    selectedValue: activeRole,
                    onSelected: (val) =>
                        ref.read(employeeRoleFilterProvider.notifier).state = val,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  PgSearchField(
                    controller: _searchController,
                    hintText: 'Search employee name, role, or PG...',
                    onChanged: (val) => ref
                        .read(employeeSearchQueryProvider.notifier)
                        .state = val,
                  ),
                  if (allItems.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Active Staff: ${allItems.where((e) => e.isActive).length}',
                          style: textTheme.labelSmall,
                        ),
                        Text(
                          'Monthly Payroll: ${AppFormatters.currency(monthlyPayroll)}',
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
                loading: () =>
                    const PgLoadingState(message: 'Loading staff directory...'),
                error: (e, _) => PgErrorState(
                  message: e.toString().replaceFirst('Exception: ', ''),
                  onRetry: () => ref.invalidate(employeesProvider),
                ),
                data: (items) {
                  if (properties.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.apartment_rounded,
                      title: 'Add a PG Location First',
                      message:
                          'Create a PG location before onboarding employees and tracking attendance.',
                      actionLabel: 'Go to PG Locations',
                      onAction: () => context.push(AppRoutes.locations),
                    );
                  }

                  if (allItems.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.badge_outlined,
                      title: 'No Employees Added Yet',
                      message:
                          'Add watchmen, cleaners, cooks, and managers to track attendance, advances, and monthly salaries.',
                      actionLabel: canManage ? '+ Add Employee' : null,
                      onAction: canManage
                          ? () => context.push(AppRoutes.addEmployee)
                          : null,
                    );
                  }

                  if (items.isEmpty) {
                    return const PgEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Staff',
                      message:
                          'Clear your search or switch the role filter above.',
                    );
                  }

                  return RefreshIndicator(
                    color: colors.primary,
                    onRefresh: () async {
                      ref.invalidate(employeesProvider);
                      await ref.read(employeesProvider.future);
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
                        final emp = items[index];
                        return PgCard(
                          onTap: () => context.push(
                            AppRoutes.employeeDetailPath(emp.id),
                          ),
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              PgAvatar(name: emp.fullName, radius: 23),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            emp.fullName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.titleMedium
                                                ?.copyWith(
                                              color: colors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        if (!emp.isActive) ...[
                                          const SizedBox(width: AppSpacing.xs),
                                          const PgStatusBadge(
                                            label: 'Inactive',
                                            tone: PgBadgeTone.neutral,
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${emp.role.label} • ${emp.propertyName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${AppFormatters.currency(emp.monthlySalary)}/mo • ${emp.shiftTiming}',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: colors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: colors.textSecondary,
                                size: 20,
                              ),
                            ],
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
                  label: '+ Add Employee',
                  onPressed: () => context.push(AppRoutes.addEmployee),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
