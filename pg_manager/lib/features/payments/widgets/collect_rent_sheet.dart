import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/features/payments/providers/rent_provider.dart';

Future<void> showCollectRentBottomSheet({
  required BuildContext context,
  required WidgetRef ref,
  required RentRecord record,
}) {
  final formKey = GlobalKey<FormState>();
  final amountController =
      TextEditingController(text: record.dueAmount.toStringAsFixed(0));
  final refController = TextEditingController();
  final notesController = TextEditingController();

  var selectedMethod = PaymentMethod.upi;
  var paymentDate = DateTime.now();
  var isAdvance = false;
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
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Collect Rent • ${record.tenantName}',
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${record.roomBedLabel} • Due: ${AppFormatters.currency(record.dueAmount)}',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Amount Received (₹)',
                      controller: amountController,
                      prefixIcon: Icons.currency_rupee_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) => AppValidators.positiveAmount(
                        v,
                        fieldName: 'Payment amount',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Payment Method', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: PaymentMethod.values.map((method) {
                        final selected = selectedMethod == method;
                        return ChoiceChip(
                          label: Text(method.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) =>
                              setModalState(() => selectedMethod = method),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Payment Date',
                            controller: TextEditingController(
                              text: AppFormatters.date(paymentDate),
                            ),
                            readOnly: true,
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: sheetContext,
                                initialDate: paymentDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 30)),
                              );
                              if (picked != null) {
                                setModalState(() => paymentDate = picked);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Reference / UTR (Optional)',
                            controller: refController,
                            hintText: 'UPI Ref #',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Mark as Advance Rent Payment',
                        style: textTheme.titleSmall,
                      ),
                      value: isAdvance,
                      activeTrackColor: colors.primary,
                      onChanged: (val) =>
                          setModalState(() => isAdvance = val),
                    ),
                    PgTextField(
                      label: 'Payment Notes (Optional)',
                      controller: notesController,
                      hintText: 'Partial payment, cash handed to manager...',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PgPrimaryButton(
                      label: 'Record Payment',
                      icon: Icons.check_circle_outline_rounded,
                      isLoading: isSubmitting,
                      onPressed: () async {
                        if (!(formKey.currentState?.validate() ?? false)) {
                          return;
                        }
                        setModalState(() => isSubmitting = true);
                        final amount =
                            double.parse(amountController.text.trim());
                        final failure = await ref
                            .read(rentMutationControllerProvider)
                            .collectPayment(
                              rentRecordId: record.id,
                              amount: amount,
                              method: selectedMethod,
                              paymentDate: paymentDate,
                              isAdvancePayment: isAdvance,
                              referenceNumber: refController.text,
                              notes: notesController.text,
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
                          'Recorded ${AppFormatters.currency(amount)} from ${record.tenantName}.',
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showAdjustRentChargesBottomSheet({
  required BuildContext context,
  required WidgetRef ref,
  required RentRecord record,
}) {
  final formKey = GlobalKey<FormState>();
  final discountController =
      TextEditingController(text: record.discountAmount.toStringAsFixed(0));
  final lateFeeController =
      TextEditingController(text: record.lateFeeAmount.toStringAsFixed(0));
  final notesController = TextEditingController(text: record.notes ?? '');
  var isSubmitting = false;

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
                    'Discount & Late Fee • ${record.tenantName}',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Base Monthly Rent: ${AppFormatters.currency(record.baseRent)}',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: PgTextField(
                          label: 'Discount (₹)',
                          controller: discountController,
                          keyboardType: TextInputType.number,
                          validator: (v) => AppValidators.positiveAmount(
                            v,
                            fieldName: 'Discount',
                            allowZero: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: PgTextField(
                          label: 'Late Fee (₹)',
                          controller: lateFeeController,
                          keyboardType: TextInputType.number,
                          validator: (v) => AppValidators.positiveAmount(
                            v,
                            fieldName: 'Late fee',
                            allowZero: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PgTextField(
                    label: 'Adjustment Reason (Optional)',
                    controller: notesController,
                    hintText: 'Early bird discount / late payment fee...',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PgPrimaryButton(
                    label: 'Apply Adjustments',
                    isLoading: isSubmitting,
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setModalState(() => isSubmitting = true);
                      final failure = await ref
                          .read(rentMutationControllerProvider)
                          .applyAdjustments(
                            rentRecordId: record.id,
                            discountAmount:
                                double.parse(discountController.text.trim()),
                            lateFeeAmount:
                                double.parse(lateFeeController.text.trim()),
                            notes: notesController.text,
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
                        'Rent charges updated for ${record.tenantName}.',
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
