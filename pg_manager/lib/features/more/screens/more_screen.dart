import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/presentation/providers/theme_provider.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text(
          'Are you sure you want to sign out of your PG Manager account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(96, 42),
              backgroundColor: AppColors.error,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await ref.read(authControllerProvider.notifier).logout();
    if (!context.mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) {
      return const Scaffold(
        body: PgLoadingState(message: 'Loading menu...'),
      );
    }

    final modules = <_MoreMenuItem>[
      _MoreMenuItem(
        title: 'PG Locations',
        subtitle: 'Manage multiple PG buildings & property settings',
        icon: Icons.apartment_rounded,
        route: AppRoutes.locations,
        enabled: user.hasPermission(AppPermission.manageLocations) ||
            user.role == UserRole.manager,
      ),
      _MoreMenuItem(
        title: 'Services & Complaints',
        subtitle: 'Track maintenance tickets, repairs & assignments',
        icon: Icons.build_circle_outlined,
        route: AppRoutes.services,
        enabled: user.hasPermission(AppPermission.manageComplaints),
      ),
      _MoreMenuItem(
        title: 'Employees',
        subtitle: 'Staff directory, attendance, leaves & salaries',
        icon: Icons.badge_outlined,
        route: AppRoutes.employees,
        enabled: user.hasPermission(AppPermission.manageEmployeesAndSalaries),
      ),
      _MoreMenuItem(
        title: 'Reports & Analytics',
        subtitle: 'Monthly P&L, occupancy trends, PDF & Excel export',
        icon: Icons.bar_chart_rounded,
        route: AppRoutes.reports,
        enabled: user.hasPermission(AppPermission.viewFinancialReports),
      ),
      _MoreMenuItem(
        title: 'Notices & Announcements',
        subtitle: 'Broadcast property-wide or building notices',
        icon: Icons.campaign_outlined,
        route: AppRoutes.notices,
        enabled: user.hasPermission(AppPermission.manageNoticesAndVisitors),
      ),
      _MoreMenuItem(
        title: 'Visitor Register',
        subtitle: 'Log guest entries, check-outs & room visits',
        icon: Icons.how_to_reg_outlined,
        route: AppRoutes.visitors,
        enabled: user.hasPermission(AppPermission.manageNoticesAndVisitors),
      ),
      const _MoreMenuItem(
        title: 'Settings',
        subtitle: 'Language, notifications, backup & business settings',
        icon: Icons.settings_outlined,
        route: AppRoutes.settings,
        enabled: true,
      ),
    ];

    return Scaffold(
      appBar: const PgAppBar(
        title: 'More',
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
                    radius: 24,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${user.businessName} • ${AppFormatters.phone(user.phone)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  PgStatusBadge(
                    label: user.role.label,
                    tone: PgBadgeTone.primary,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PgCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              child: Column(
                children: [
                  for (var i = 0; i < modules.length; i++) ...[
                    _MoreTile(item: modules[i]),
                    if (i < modules.length - 1) const Divider(indent: 56),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PgCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.softPurple,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    size: 20,
                    color: colors.primary,
                  ),
                ),
                title: Text(
                  'Dark Mode',
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  isDark ? 'Dark theme enabled' : 'Light theme enabled',
                  style: textTheme.bodySmall,
                ),
                value: isDark,
                activeTrackColor: colors.primary,
                onChanged: (_) =>
                    ref.read(themeModeProvider.notifier).toggleLightDark(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PgSecondaryButton(
              label: 'Sign Out',
              icon: Icons.logout_rounded,
              foregroundColor: colors.error,
              onPressed: () => _confirmLogout(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreMenuItem {
  const _MoreMenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.enabled,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final bool enabled;
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({required this.item});

  final _MoreMenuItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return ListTile(
      onTap: () {
        if (!item.enabled) {
          PgFeedback.showWarning(
            context,
            'Your role does not have access to ${item.title}.',
          );
          return;
        }
        context.push(item.route);
      },
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: item.enabled ? colors.softPurple : colors.background,
          borderRadius: AppRadius.smAll,
        ),
        child: Icon(
          item.icon,
          size: 20,
          color: item.enabled ? colors.primary : colors.textSecondary,
        ),
      ),
      title: Text(
        item.title,
        style: textTheme.titleSmall?.copyWith(
          color: item.enabled ? colors.textPrimary : colors.textSecondary,
        ),
      ),
      subtitle: Text(
        item.subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodySmall,
      ),
      trailing: Icon(
        item.enabled ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
        size: 20,
        color: colors.textSecondary,
      ),
    );
  }
}
