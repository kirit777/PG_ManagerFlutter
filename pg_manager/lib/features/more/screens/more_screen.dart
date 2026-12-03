import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/presentation/providers/theme_provider.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const [];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) {
      return const Scaffold(
        body: PgLoadingState(message: 'Loading menu...'),
      );
    }

    final modules = <_MoreModuleItem>[
      _MoreModuleItem(
        title: context.tr('pg_locations'),
        subtitle: properties.isEmpty
            ? 'Add your first PG or hostel building'
            : '${properties.length} ${properties.length == 1 ? 'location' : 'locations'} active',
        icon: Icons.apartment_rounded,
        route: AppRoutes.locations,
        isAllowed: true,
      ),
      _MoreModuleItem(
        title: context.tr('services_complaints'),
        subtitle: 'Track plumbing, Wi-Fi, cleaning & electrical tickets',
        icon: Icons.build_circle_outlined,
        route: AppRoutes.services,
        isAllowed: true,
      ),
      _MoreModuleItem(
        title: context.tr('employees'),
        subtitle: 'Manage watchmen, cooks, cleaners & staff salaries',
        icon: Icons.badge_outlined,
        route: AppRoutes.employees,
        isAllowed: user.hasPermission(AppPermission.manageEmployeesAndSalaries),
      ),
      _MoreModuleItem(
        title: context.tr('reports_analytics'),
        subtitle: 'Revenue, expenses, occupancy & PDF/Excel exports',
        icon: Icons.bar_chart_rounded,
        route: AppRoutes.reports,
        isAllowed: user.hasPermission(AppPermission.viewFinancialReports),
      ),
      _MoreModuleItem(
        title: context.tr('notices_announcements'),
        subtitle: 'Broadcast announcements to specific PGs or all tenants',
        icon: Icons.campaign_outlined,
        route: AppRoutes.notices,
        isAllowed: user.hasPermission(AppPermission.manageNoticesAndVisitors),
      ),
      _MoreModuleItem(
        title: context.tr('visitor_register'),
        subtitle: 'Track guest entry & exit logs across properties',
        icon: Icons.how_to_reg_outlined,
        route: AppRoutes.visitors,
        isAllowed: user.hasPermission(AppPermission.manageNoticesAndVisitors),
      ),
      _MoreModuleItem(
        title: context.tr('settings'),
        subtitle: 'Country, 14 languages, reminders & data backup',
        icon: Icons.settings_outlined,
        route: AppRoutes.settings,
        isAllowed: true,
      ),
    ].where((m) => m.isAllowed).toList();

    return Scaffold(
      appBar: PgAppBar(
        title: context.tr('tab_more'),
        showBackButton: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            PgCard(
              onTap: () => context.push(AppRoutes.profile),
              child: Row(
                children: [
                  PgAvatar(
                    name: user.fullName,
                    imageUrl: user.photoUrl,
                    radius: 26,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        PgStatusBadge(
                          label: user.role.label,
                          tone: PgBadgeTone.primary,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: modules.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final item = modules[index];
                return PgCard(
                  onTap: () => context.push(item.route),
                  padding: const EdgeInsets.all(AppSpacing.md),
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
                          item.icon,
                          color: colors.primary,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: textTheme.titleSmall?.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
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
            const SizedBox(height: AppSpacing.md),
            PgCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xxs,
              ),
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_outlined,
                  color: colors.primary,
                ),
                title: Text(
                  context.tr('dark_mode_theme'),
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  isDark ? 'Dark palette active' : 'Soft light palette active',
                  style: textTheme.bodySmall,
                ),
                value: isDark,
                activeTrackColor: colors.primary,
                onChanged: (_) {
                  ref.read(themeModeProvider.notifier).toggleLightDark();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreModuleItem {
  const _MoreModuleItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.isAllowed,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final bool isAllowed;
}
