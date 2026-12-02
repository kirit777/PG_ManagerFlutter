import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';

class RentRecordCard extends StatelessWidget {
  const RentRecordCard({
    required this.record,
    required this.canCollect,
    required this.onCollect,
    required this.onAdjustCharges,
    required this.onWhatsAppReminder,
    required this.onShareReceipt,
    super.key,
    this.showPropertyName = false,
  });

  final RentRecord record;
  final bool canCollect;
  final VoidCallback onCollect;
  final VoidCallback onAdjustCharges;
  final VoidCallback onWhatsAppReminder;
  final VoidCallback onShareReceipt;
  final bool showPropertyName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final statusTone = switch (record.status) {
      RentStatus.paid => PgBadgeTone.success,
      RentStatus.partiallyPaid => PgBadgeTone.warning,
      RentStatus.pending => PgBadgeTone.primary,
      RentStatus.overdue => PgBadgeTone.error,
    };

    return PgCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PgAvatar(name: record.tenantName, radius: 21),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.tenantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      showPropertyName
                          ? '${record.propertyName} • ${record.roomBedLabel}'
                          : record.roomBedLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              PgStatusBadge(
                label: record.status.label,
                tone: statusTone,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _AmountColumn(
                  label: 'Payable',
                  amount: AppFormatters.currency(record.netPayable),
                  valueColor: colors.textPrimary,
                ),
              ),
              Expanded(
                child: _AmountColumn(
                  label: 'Paid',
                  amount: AppFormatters.currency(record.paidAmount),
                  valueColor: colors.success,
                ),
              ),
              Expanded(
                child: _AmountColumn(
                  label: 'Balance Due',
                  amount: AppFormatters.currency(record.dueAmount),
                  valueColor:
                      record.dueAmount > 0 ? colors.error : colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (canCollect && !record.isSettled)
                _ActionPill(
                  label: 'Collect Rent',
                  icon: Icons.currency_rupee_rounded,
                  isPrimary: true,
                  onTap: onCollect,
                ),
              if (canCollect && !record.isSettled)
                _ActionPill(
                  label: 'Discount / Fee',
                  icon: Icons.tune_rounded,
                  onTap: onAdjustCharges,
                ),
              if (!record.isSettled)
                _ActionPill(
                  label: 'Remind',
                  icon: Icons.chat_bubble_outline_rounded,
                  onTap: onWhatsAppReminder,
                ),
              if (record.paidAmount > 0)
                _ActionPill(
                  label: 'PDF Receipt',
                  icon: Icons.picture_as_pdf_outlined,
                  onTap: onShareReceipt,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AmountColumn extends StatelessWidget {
  const _AmountColumn({
    required this.label,
    required this.amount,
    required this.valueColor,
  });

  final String label;
  final String amount;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          amount,
          style: textTheme.titleSmall?.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: isPrimary ? colors.primary : colors.background,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: isPrimary ? colors.primary : colors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isPrimary ? Colors.white : colors.primary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: isPrimary ? Colors.white : colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
