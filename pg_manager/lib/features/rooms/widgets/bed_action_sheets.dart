import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';

Future<void> showEditBedBottomSheet({
  required BuildContext context,
  required WidgetRef ref,
  required PgBed bed,
}) {
  final formKey = GlobalKey<FormState>();
  final rentController =
      TextEditingController(text: bed.monthlyRent.toStringAsFixed(0));
  final notesController = TextEditingController(text: bed.notes ?? '');
  var selectedStatus = bed.status;
  var isSaving = false;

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
                    'Edit ${bed.bedNumber} (Room ${bed.roomNumber})',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PgTextField(
                    label: 'Monthly Bed Rent (₹)',
                    controller: rentController,
                    prefixIcon: Icons.currency_rupee_rounded,
                    keyboardType: TextInputType.number,
                    validator: (v) => AppValidators.positiveAmount(
                      v,
                      fieldName: 'Monthly rent',
                    ),
                  ),
                  if (!bed.isOccupied) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Bed Availability Status',
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: [
                        BedStatus.available,
                        BedStatus.reserved,
                        BedStatus.maintenance,
                      ].map((status) {
                        final selected = selectedStatus == status;
                        return ChoiceChip(
                          label: Text(status.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) {
                            setModalState(() => selectedStatus = status);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  PgTextField(
                    label: 'Bed Notes (Optional)',
                    controller: notesController,
                    hintText: 'Window side, corner bed, etc.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PgPrimaryButton(
                    label: 'Save Bed Settings',
                    isLoading: isSaving,
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setModalState(() => isSaving = true);
                      final failure = await ref
                          .read(roomMutationControllerProvider)
                          .updateBedDetails(
                            bedId: bed.id,
                            roomId: bed.roomId,
                            propertyId: bed.propertyId,
                            monthlyRent:
                                double.parse(rentController.text.trim()),
                            status: selectedStatus,
                            notes: notesController.text,
                          );

                      if (!sheetContext.mounted) return;
                      setModalState(() => isSaving = false);

                      if (failure != null) {
                        PgFeedback.showError(sheetContext, failure.message);
                        return;
                      }
                      Navigator.of(sheetContext).pop();
                      PgFeedback.showSuccess(
                        context,
                        '${bed.bedNumber} updated successfully.',
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showAssignTenantBottomSheet({
  required BuildContext context,
  required WidgetRef ref,
  required PgBed bed,
}) {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final rentController =
      TextEditingController(text: bed.monthlyRent.toStringAsFixed(0));
  var isSaving = false;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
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
                    'Assign Tenant to ${bed.bedNumber}',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Room ${bed.roomNumber} • Standard Rent ${AppFormatters.currency(bed.monthlyRent)}/mo',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PgTextField(
                    label: 'Tenant Full Name',
                    controller: nameController,
                    hintText: 'Aarav Patel',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) => AppValidators.requiredField(
                      v,
                      fieldName: 'Tenant name',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PgTextField(
                    label: 'Tenant Mobile Number',
                    controller: phoneController,
                    hintText: '9876543210',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    validator: AppValidators.mobileNumber,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PgTextField(
                    label: 'Agreed Monthly Rent (₹)',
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
                    label: 'Assign & Mark Occupied',
                    icon: Icons.person_add_alt_1_rounded,
                    isLoading: isSaving,
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setModalState(() => isSaving = true);
                      final failure = await ref
                          .read(roomMutationControllerProvider)
                          .assignTenantToBed(
                            bedId: bed.id,
                            roomId: bed.roomId,
                            propertyId: bed.propertyId,
                            tenantName: nameController.text,
                            tenantPhone: phoneController.text,
                            agreedMonthlyRent:
                                double.parse(rentController.text.trim()),
                          );

                      if (!sheetContext.mounted) return;
                      setModalState(() => isSaving = false);

                      if (failure != null) {
                        PgFeedback.showError(sheetContext, failure.message);
                        return;
                      }
                      Navigator.of(sheetContext).pop();
                      PgFeedback.showSuccess(
                        context,
                        '${nameController.text.trim()} assigned to ${bed.bedNumber}.',
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showTransferTenantBottomSheet({
  required BuildContext context,
  required WidgetRef ref,
  required PgBed sourceBed,
  required List<RoomWithBeds> propertyRooms,
}) {
  final availableTargets = <PgBed>[];
  for (final roomItem in propertyRooms) {
    for (final b in roomItem.beds) {
      if (b.id != sourceBed.id && b.isAvailable) {
        availableTargets.add(b);
      }
    }
  }

  PgBed? selectedTarget =
      availableTargets.isNotEmpty ? availableTargets.first : null;
  var isTransferring = false;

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
                  'Transfer ${sourceBed.tenantName ?? 'Tenant'}',
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  'From Room ${sourceBed.roomNumber} • ${sourceBed.bedNumber}',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                if (availableTargets.isEmpty)
                  const PgEmptyState(
                    icon: Icons.bed_outlined,
                    title: 'No Vacant Beds Available',
                    message:
                        'Add another bed or vacate an existing bed in this PG before transferring.',
                  )
                else ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: availableTargets.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final target = availableTargets[index];
                        final selected = selectedTarget?.id == target.id;
                        return InkWell(
                          onTap: () =>
                              setModalState(() => selectedTarget = target),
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
                                        'Room ${target.roomNumber} • ${target.bedNumber}',
                                        style: textTheme.titleSmall?.copyWith(
                                          color: selected
                                              ? colors.primary
                                              : colors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${AppFormatters.currency(target.monthlyRent)} / month',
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
                  const SizedBox(height: AppSpacing.lg),
                  PgPrimaryButton(
                    label: 'Confirm Room Transfer',
                    icon: Icons.swap_horiz_rounded,
                    isLoading: isTransferring,
                    onPressed: selectedTarget == null
                        ? null
                        : () async {
                            setModalState(() => isTransferring = true);
                            final failure = await ref
                                .read(roomMutationControllerProvider)
                                .transferTenantBetweenBeds(
                                  sourceBedId: sourceBed.id,
                                  sourceRoomId: sourceBed.roomId,
                                  targetBedId: selectedTarget!.id,
                                  targetRoomId: selectedTarget!.roomId,
                                  propertyId: sourceBed.propertyId,
                                );

                            if (!sheetContext.mounted) return;
                            setModalState(() => isTransferring = false);

                            if (failure != null) {
                              PgFeedback.showError(
                                  sheetContext, failure.message);
                              return;
                            }
                            Navigator.of(sheetContext).pop();
                            PgFeedback.showSuccess(
                              context,
                              'Transferred to Room ${selectedTarget!.roomNumber} (${selectedTarget!.bedNumber}).',
                            );
                          },
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}
