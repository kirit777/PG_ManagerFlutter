import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/app_constants.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/dashboard_summary.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/activity_feed_tile.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _openNotificationsSheet(BuildContext context, int unreadCount) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Notifications',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                PgEmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: unreadCount > 0
                      ? '$unreadCount Unread Alerts'
                      : 'All Caught Up',
                  message:
                      'Rent reminders, agreement expiry alerts, and urgent maintenance updates will appear here.',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return const Scaffold(
        body: PgLoadingState(message: 'Loading workspace...'),
      );
    }

    final propertiesAsync = ref.watch(accessiblePropertiesProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
    final properties = propertiesAsync.valueOrNull ?? const <PgProperty>[];
    final firstName = user.fullName.trim().split(RegExp(r'\s+')).first;
    final unreadNotifications =
        summaryAsync.valueOrNull?.unreadNotifications ?? 0;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: AppRadius.smAll,
              ),
              child: const Icon(
                Icons.home_work_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              AppConstants.appName,
              style: textTheme.headlineSmall?.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Notifications',
                icon: Icon(
                  Icons.notifications_none_rounded,
                  color: colors.textPrimary,
                  size: 24,
                ),
                onPressed: () =>
                    _openNotificationsSheet(context, unreadNotifications),
              ),
              if (unreadNotifications > 0)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colors.error,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: InkWell(
              onTap: () => context.push(AppRoutes.profile),
              borderRadius: AppRadius.pillAll,
              child: PgAvatar(
                name: user.fullName,
                imageUrl: user.photoUrl,
                radius: 18,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: colors.primary,
          onRefresh: () async {
            ref.invalidate(accessiblePropertiesProvider);
            ref.invalidate(dashboardSummaryProvider);
            await ref.read(dashboardSummaryProvider.future);
          },
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Text(
                '${_greetingText()}, $firstName',
                style: textTheme.headlineMedium?.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "Here's your PG overview today.",
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PropertySelectorCard(
                properties: properties,
                selectedPropertyId: selectedPropertyId,
                onSelected: (propertyId) {
                  ref
                      .read(selectedPropertyIdProvider.notifier)
                      .selectProperty(propertyId);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              summaryAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                  child: PgLoadingState(message: 'Calculating live metrics...'),
                ),
                error: (error, _) => PgErrorState(
                  message: error.toString().replaceFirst('Exception: ', ''),
                  onRetry: () {
                    ref.invalidate(accessiblePropertiesProvider);
                    ref.invalidate(dashboardSummaryProvider);
                  },
                ),
                data: (summary) => _DashboardContent(
                  user: user,
                  properties: properties,
                  summary: summary,
                  isFilteredToSingleProperty: selectedPropertyId != null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.user,
    required this.properties,
    required this.summary,
    required this.isFilteredToSingleProperty,
  });

  final AppUser user;
  final List<PgProperty> properties;
  final DashboardSummary summary;
  final bool isFilteredToSingleProperty;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (properties.isEmpty && user.hasPermission(AppPermission.manageLocations))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: PgCard(
              backgroundColor: colors.softPurple,
              borderColor: colors.primary.withValues(alpha: 0.25),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Set up your first PG building',
                          style: textTheme.titleSmall?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Add a PG location to unlock rooms, beds, tenants, and rent tracking.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  PgPrimaryButton(
                    label: 'Add PG',
                    icon: Icons.add_rounded,
                    expanded: false,
                    onPressed: () => context.push(AppRoutes.locations),
                  ),
                ],
              ),
            ),
          ),
        PgHeroOccupancyCard(
          occupiedBeds: summary.occupiedBeds,
          totalBeds: summary.totalBeds,
          onTap: () => context.go(AppRoutes.rooms),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: PgMetricTile(
                label: 'Monthly Collection',
                value: AppFormatters.currency(summary.monthlyCollection),
                icon: Icons.account_balance_wallet_outlined,
                tone: PgBadgeTone.success,
                onTap: () => context.go(AppRoutes.finance),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PgMetricTile(
                label: 'Pending Dues',
                value: AppFormatters.currency(summary.pendingDues),
                icon: Icons.warning_amber_rounded,
                tone: PgBadgeTone.error,
                onTap: () => context.go(AppRoutes.finance),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        PgCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: _CompactOperationalStat(
                  label: isFilteredToSingleProperty ? 'Available' : 'Locations',
                  value: isFilteredToSingleProperty
                      ? '${summary.availableBeds} Beds'
                      : '${summary.totalLocations}',
                ),
              ),
              _VerticalStatDivider(color: colors.border),
              Expanded(
                child: _CompactOperationalStat(
                  label: 'Rooms',
                  value: '${summary.totalRooms}',
                ),
              ),
              _VerticalStatDivider(color: colors.border),
              Expanded(
                child: _CompactOperationalStat(
                  label: 'Expenses',
                  value: AppFormatters.compactCurrency(summary.monthlyExpenses),
                ),
              ),
              _VerticalStatDivider(color: colors.border),
              Expanded(
                child: _CompactOperationalStat(
                  label: 'Complaints',
                  value: '${summary.openComplaints}',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const PgSectionHeader(title: 'Quick Actions'),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: PgQuickActionTile(
                label: 'Add Tenant',
                icon: Icons.person_add_alt_1_outlined,
                onTap: () {
                  if (!user.hasPermission(AppPermission.manageTenants)) {
                    PgFeedback.showWarning(
                      context,
                      'Your role does not permit adding tenants.',
                    );
                    return;
                  }
                  context.go(AppRoutes.tenants);
                },
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: PgQuickActionTile(
                label: 'Collect Rent',
                icon: Icons.currency_rupee_rounded,
                onTap: () {
                  if (!user
                      .hasPermission(AppPermission.collectRentAndPayments)) {
                    PgFeedback.showWarning(
                      context,
                      'Your role does not permit rent collection.',
                    );
                    return;
                  }
                  context.go(AppRoutes.finance);
                },
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: PgQuickActionTile(
                label: 'Add Expense',
                icon: Icons.receipt_long_outlined,
                onTap: () {
                  if (!user.hasPermission(AppPermission.manageExpenses)) {
                    PgFeedback.showWarning(
                      context,
                      'Your role does not permit recording expenses.',
                    );
                    return;
                  }
                  context.go(AppRoutes.finance);
                },
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: PgQuickActionTile(
                label: 'Raise Complaint',
                icon: Icons.build_circle_outlined,
                onTap: () => context.push(AppRoutes.services),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        PgSectionHeader(
          title: 'Recent Activity',
          actionLabel:
              summary.recentActivities.isNotEmpty ? 'Reports' : null,
          onActionTap: summary.recentActivities.isNotEmpty
              ? () => context.push(AppRoutes.reports)
              : null,
        ),
        const SizedBox(height: AppSpacing.xs),
        if (summary.recentActivities.isEmpty)
          const PgCard(
            child: PgEmptyState(
              icon: Icons.history_rounded,
              title: 'No Recent Activity',
              message:
                  'Tenant check-ins, rent collections, expenses, and complaint updates will appear here automatically.',
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: summary.recentActivities.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              return ActivityFeedTile(
                activity: summary.recentActivities[index],
              );
            },
          ),
      ],
    );
  }
}

class _CompactOperationalStat extends StatelessWidget {
  const _CompactOperationalStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleSmall?.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _VerticalStatDivider extends StatelessWidget {
  const _VerticalStatDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: color,
    );
  }
}
