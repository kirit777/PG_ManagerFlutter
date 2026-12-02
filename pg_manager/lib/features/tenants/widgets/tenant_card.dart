import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';

class TenantCard extends StatelessWidget {
  const TenantCard({
    required this.tenant,
    required this.onTap,
    super.key,
    this.showPropertyName = false,
  });

  final PgTenant tenant;
  final VoidCallback onTap;
  final bool showPropertyName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final statusTone = switch (tenant.status) {
      TenantStatus.active => PgBadgeTone.success,
      TenantStatus.reserved => PgBadgeTone.warning,
      TenantStatus.checkedOut => PgBadgeTone.neutral,
    };

    return PgCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          PgAvatar(
            name: tenant.fullName,
            radius: 23,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tenant.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  showPropertyName
                      ? '${tenant.propertyName} • ${tenant.roomBedLabel}'
                      : tenant.roomBedLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${AppFormatters.currency(tenant.monthlyRent)}/mo • KYC: ${tenant.policeVerificationStatus.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          PgStatusBadge(
            label: tenant.status.label,
            tone: statusTone,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Icon(
            Icons.chevron_right_rounded,
            color: colors.textSecondary,
            size: 20,
          ),
        ],
      ),
    );
  }
}
