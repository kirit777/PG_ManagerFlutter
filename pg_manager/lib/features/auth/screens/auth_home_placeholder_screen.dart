import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/presentation/providers/theme_provider.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class AuthHomePlaceholderScreen extends ConsumerWidget {
  const AuthHomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final firebaseStatus =
        ref.watch(firebaseBootstrapServiceProvider).statusMessage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) {
      return const Scaffold(
        body: PgLoadingState(message: 'Restoring workspace...'),
      );
    }

    final firstName = user.fullName.trim().split(RegExp(r'\s+')).first;
    final permissionCount = RolePermissions.permissionsFor(user.role).length;

    return Scaffold(
      appBar: PgAppBar(
        title: 'PG Manager',
        showBackButton: false,
        actions: [
          IconButton(
            tooltip: isDark ? 'Light Mode' : 'Dark Mode',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: colors.textPrimary,
            ),
            onPressed: () =>
                ref.read(themeModeProvider.notifier).toggleLightDark(),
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
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good Morning, $firstName',
                        style: textTheme.headlineMedium?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.businessName,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                PgStatusBadge(
                  label: user.role.label,
                  tone: PgBadgeTone.primary,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: colors.success,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Phase 03 • Mobile Auth Active',
                        style: textTheme.titleSmall?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  _InfoLine(
                    label: 'Mobile Number',
                    value: AppFormatters.phone(user.phone),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _InfoLine(label: 'Workspace ID', value: user.businessId),
                  const SizedBox(height: AppSpacing.xs),
                  _InfoLine(
                    label: 'Role Permissions',
                    value: '$permissionCount active permissions (${user.role.label})',
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _InfoLine(label: 'Backend Status', value: firebaseStatus),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PgPrimaryButton(
              label: 'Manage Account & Profile',
              icon: Icons.person_outline_rounded,
              onPressed: () => context.push(AppRoutes.profile),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(label, style: textTheme.bodySmall),
        ),
        Expanded(
          child: Text(
            value,
            style: textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
