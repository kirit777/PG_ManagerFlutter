import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/features/tenants/providers/tenant_provider.dart';

Future<void> showTenantRoomTransferSheet({
  required BuildContext context,
  required WidgetRef ref,
  required PgTenant tenant,
  required List<PgProperty> properties,
  required List<RoomWithBeds> allRooms,
}) {
  final availableBeds = <PgBed>[];
  for (final r in allRooms) {
    for (final b in r.beds) {
      if (b.id != tenant.bedId && b.isAvailable) {
        availableBeds.add(b);
      }
    }
  }

  PgBed? selectedBed = availableBeds.isNotEmpty ? availableBeds.first : null;
  final rentController = TextEditingController(
    text: (selectedBed?.monthlyRent ?? tenant.monthlyRent).toStringAsFixed(0),
  );
  final formKey = GlobalKey<FormState>();
  var isSubmitting = false;

  String propertyNameFor(String propertyId) {
    for (final p in properties) {
      if (p.id == propertyId) return p.name;
    }
    return tenant.propertyName;
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final colors = context.colors;
          final textTheme = Theme.of(context).textTheme;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Room Transfer • ${tenant.fullName}',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Current: ${tenant.propertyName} (${tenant.roomBedLabel})',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (availableBeds.isEmpty)
                    const PgEmptyState(
                      icon: Icons.bed_outlined,
                      title: 'No Available Beds',
                      message:
                          'Add a new bed or check out an existing tenant before transferring.',
                    )
                  else ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: availableBeds.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, index) {
                          final bed = availableBeds[index];
                          final selected = selectedBed?.id == bed.id;
                          final propName = propertyNameFor(bed.propertyId);
                          return InkWell(
                            onTap: () {
                              setModalState(() {
                                selectedBed = bed;
                                rentController.text =
                                    bed.monthlyRent.toStringAsFixed(0);
                              });
                            },
                            borderRadius: AppRadius.mdAll,
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: selected
                                    ? colors.softPurple
                                    : colors.surface,
                                borderRadius: AppRadius.mdAll,
                                border: Border.all(
                                  color: selected
                                      ? colors.primary
                                      : colors.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.bed_outlined,
                                    color: selected
                                        ? colors.primary
                                        : colors.textSecondary,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$propName • Room ${bed.roomNumber} (${bed.bedNumber})',
                                          style: textTheme.titleSmall?.copyWith(
                                            color: selected
                                                ? colors.primary
                                                : colors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${AppFormatters.currency(bed.monthlyRent)} / month',
                                          style: textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: colors.primary,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'New Monthly Rent (₹)',
                      controller: rentController,
                      prefixIcon: Icons.currency_rupee_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) => AppValidators.positiveAmount(
                        v,
                        fieldName: 'Monthly rent',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PgPrimaryButton(
                      label: 'Confirm Transfer',
                      icon: Icons.swap_horiz_rounded,
                      isLoading: isSubmitting,
                      onPressed: selectedBed == null
                          ? null
                          : () async {
                              if (!(formKey.currentState?.validate() ?? false)) {
                                return;
                              }
                              setModalState(() => isSubmitting = true);
                              final target = selectedBed!;
                              final failure = await ref
                                  .read(tenantMutationControllerProvider)
                                  .transferTenantRoom(
                                    tenantId: tenant.id,
                                    targetPropertyId: target.propertyId,
                                    targetPropertyName:
                                        propertyNameFor(target.propertyId),
                                    targetRoomId: target.roomId,
                                    targetRoomNumber: target.roomNumber,
                                    targetBedId: target.id,
                                    targetBedNumber: target.bedNumber,
                                    newMonthlyRent: double.parse(
                                      rentController.text.trim(),
                                    ),
                                  );

                              if (!sheetContext.mounted) return;
                              setModalState(() => isSubmitting = false);

                              if (failure != null) {
                                PgFeedback.showError(
                                  sheetContext,
                                  failure.message,
                                );
                                return;
                              }
                              Navigator.of(sheetContext).pop();
                              PgFeedback.showSuccess(
                                context,
                                '${tenant.fullName} transferred to Room ${target.roomNumber} (${target.bedNumber}).',
                              );
                            },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showTenantCheckOutSheet({
  required BuildContext context,
  required WidgetRef ref,
  required PgTenant tenant,
}) {
  var leavingDate = DateTime.now();
  var depositRefunded = true;
  final notesController = TextEditingController();
  var isSubmitting = false;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final colors = context.colors;
          final textTheme = Theme.of(context).textTheme;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Check Out • ${tenant.fullName}',
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  '${tenant.propertyName} • ${tenant.roomBedLabel}',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                PgTextField(
                  label: 'Check-Out Date',
                  controller: TextEditingController(
                    text: AppFormatters.date(leavingDate),
                  ),
                  prefixIcon: Icons.calendar_today_outlined,
                  readOnly: true,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: sheetContext,
                      initialDate: leavingDate,
                      firstDate: tenant.joiningDate,
                      lastDate: DateTime.now().add(const Duration(days: 60)),
                    );
                    if (picked != null) {
                      setModalState(() => leavingDate = picked);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Security Deposit Refunded (${AppFormatters.currency(tenant.securityDeposit)})',
                    style: textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    depositRefunded
                        ? 'Full deposit returned to tenant'
                        : 'Adjusted against dues or damages',
                    style: textTheme.bodySmall,
                  ),
                  value: depositRefunded,
                  activeTrackColor: colors.primary,
                  onChanged: (val) =>
                      setModalState(() => depositRefunded = val),
                ),
                const SizedBox(height: AppSpacing.sm),
                PgTextField(
                  label: 'Settlement Notes (Optional)',
                  controller: notesController,
                  hintText: 'Key returned, room inspected...',
                ),
                const SizedBox(height: AppSpacing.lg),
                PgPrimaryButton(
                  label: 'Complete Check-Out & Vacate Bed',
                  icon: Icons.logout_rounded,
                  isLoading: isSubmitting,
                  onPressed: () async {
                    setModalState(() => isSubmitting = true);
                    final failure = await ref
                        .read(tenantMutationControllerProvider)
                        .checkOutTenant(
                          tenantId: tenant.id,
                          actualLeavingDate: leavingDate,
                          depositRefunded: depositRefunded,
                          checkoutNotes: notesController.text,
                        );

                    if (!sheetContext.mounted) return;
                    setModalState(() => isSubmitting = false);

                    if (failure != null) {
                      PgFeedback.showError(sheetContext, failure.message);
                      return;
                    }
                    Navigator.of(sheetContext).pop();
                    PgFeedback.showSuccess(
                      context,
                      '${tenant.fullName} checked out. ${tenant.bedNumber} is now available.',
                    );
                  },
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
