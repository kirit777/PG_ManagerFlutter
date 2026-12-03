import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/services/providers/complaint_provider.dart';
import 'package:pg_manager/features/services/widgets/complaint_card.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class ServiceDetailScreen extends ConsumerWidget {
  const ServiceDetailScreen({
    required this.complaintId,
    super.key,
  });

  final String complaintId;

  Future<void> _showAssignDialog(
    BuildContext context,
    WidgetRef ref,
    PgComplaint complaint,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nameController =
        TextEditingController(text: complaint.assignedEmployeeName ?? '');
    var isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                      'Assign Employee / Technician',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Staff / Technician Name',
                      controller: nameController,
                      hintText: 'Ramesh Kumar',
                      prefixIcon: Icons.engineering_outlined,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Staff name',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PgPrimaryButton(
                      label: 'Confirm Assignment',
                      isLoading: isSaving,
                      onPressed: () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        setModalState(() => isSaving = true);
                        final failure = await ref
                            .read(complaintMutationControllerProvider)
                            .assignEmployee(
                              complaintId: complaint.id,
                              employeeName: nameController.text,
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
                          'Assigned to ${nameController.text.trim()}.',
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

  Future<void> _showUpdateStatusSheet(
    BuildContext context,
    WidgetRef ref,
    PgComplaint complaint,
    ComplaintStatus targetStatus,
  ) async {
    final costController =
        TextEditingController(text: complaint.repairCost.toStringAsFixed(0));
    final resolutionController =
        TextEditingController(text: complaint.resolutionDetails ?? '');
    final noteController = TextEditingController();
    var isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                    'Mark as ${targetStatus.label}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PgTextField(
                    label: 'Repair Expense Cost (₹)',
                    controller: costController,
                    prefixIcon: Icons.currency_rupee_rounded,
                    keyboardType: TextInputType.number,
                  ),
                  if (targetStatus == ComplaintStatus.resolved) ...[
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Resolution Details',
                      controller: resolutionController,
                      hintText: 'Replaced pipe valve and tested pressure...',
                      maxLines: 2,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  PgTextField(
                    label: 'Repair Note (Optional)',
                    controller: noteController,
                    hintText: 'Work update or parts replaced...',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PgPrimaryButton(
                    label: 'Save Status Update',
                    isLoading: isSaving,
                    onPressed: () async {
                      setModalState(() => isSaving = true);
                      final failure = await ref
                          .read(complaintMutationControllerProvider)
                          .updateComplaintStatus(
                            complaintId: complaint.id,
                            status: targetStatus,
                            repairCost:
                                double.tryParse(costController.text.trim()) ??
                                    complaint.repairCost,
                            resolutionDetails: resolutionController.text,
                            note: noteController.text,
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
                        'Ticket marked as ${targetStatus.label}.',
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

  Future<void> _showAddNoteSheet(
    BuildContext context,
    WidgetRef ref,
    PgComplaint complaint,
  ) async {
    final formKey = GlobalKey<FormState>();
    final noteController = TextEditingController();
    var isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                      'Add Repair Note',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Repair Update',
                      controller: noteController,
                      hintText: 'Technician inspected unit, spare ordered...',
                      maxLines: 3,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Repair note',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PgPrimaryButton(
                      label: 'Save Note',
                      isLoading: isSaving,
                      onPressed: () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        setModalState(() => isSaving = true);
                        final failure = await ref
                            .read(complaintMutationControllerProvider)
                            .addRepairNote(
                              complaintId: complaint.id,
                              note: noteController.text,
                            );

                        if (!sheetContext.mounted) return;
                        setModalState(() => isSaving = false);

                        if (failure != null) {
                          PgFeedback.showError(sheetContext, failure.message);
                          return;
                        }
                        Navigator.of(sheetContext).pop();
                        PgFeedback.showSuccess(context, 'Repair note added.');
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final complaint = ref.watch(complaintByIdProvider(complaintId));

    if (complaint == null) {
      return Scaffold(
        appBar: const PgAppBar(title: 'Service Details'),
        body: PgEmptyState(
          icon: Icons.build_circle_outlined,
          title: 'Ticket Not Found',
          message: 'This service request could not be found.',
          actionLabel: 'Back to Services',
          onAction: () => context.pop(),
        ),
      );
    }

    final canManage =
        user?.hasPermission(AppPermission.manageComplaints) ?? false;

    final statusTone = switch (complaint.status) {
      ComplaintStatus.open => PgBadgeTone.error,
      ComplaintStatus.assigned ||
      ComplaintStatus.inProgress ||
      ComplaintStatus.onHold =>
        PgBadgeTone.warning,
      ComplaintStatus.resolved => PgBadgeTone.success,
      ComplaintStatus.cancelled => PgBadgeTone.neutral,
    };

    return Scaffold(
      appBar: PgAppBar(
        title: 'Service Details',
        actions: [
          if (canManage)
            IconButton(
              tooltip: 'Edit Ticket',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  context.push(AppRoutes.editServicePath(complaint.id)),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: colors.softPurple,
                          borderRadius: AppRadius.mdAll,
                        ),
                        child: Icon(
                          ComplaintCard.iconForCategory(complaint.category),
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              complaint.title,
                              style: textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${complaint.category.label} • ${complaint.locationSubtitle}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      PgStatusBadge(
                        label: complaint.status.label,
                        tone: statusTone,
                      ),
                      PgStatusBadge(
                        label: '${complaint.priority.label} Priority',
                        tone: complaint.priority == ComplaintPriority.urgent ||
                                complaint.priority == ComplaintPriority.high
                            ? PgBadgeTone.error
                            : PgBadgeTone.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    complaint.description,
                    style: textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  _InfoRow(
                    label: 'Assigned To',
                    value: complaint.assignedEmployeeName ?? 'Unassigned',
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _InfoRow(
                    label: 'Created On',
                    value: AppFormatters.relativeDateTime(complaint.createdAt),
                  ),
                  if (complaint.expectedCompletionDate != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    _InfoRow(
                      label: 'Target Completion',
                      value: AppFormatters.date(
                        complaint.expectedCompletionDate!,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  _InfoRow(
                    label: 'Repair Cost',
                    value: AppFormatters.currency(complaint.repairCost),
                  ),
                  if (complaint.resolutionDetails != null &&
                      complaint.resolutionDetails!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    const Divider(),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Resolution Summary', style: textTheme.labelMedium),
                    const SizedBox(height: 3),
                    Text(
                      complaint.resolutionDetails!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (canManage) ...[
              const SizedBox(height: AppSpacing.md),
              PgCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Workflow & Status Actions',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: ComplaintStatus.values.map((st) {
                        final selected = complaint.status == st;
                        return ChoiceChip(
                          label: Text(st.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: selected
                              ? null
                              : (_) => _showUpdateStatusSheet(
                                    context,
                                    ref,
                                    complaint,
                                    st,
                                  ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgSecondaryButton(
                            label: 'Assign Staff',
                            icon: Icons.engineering_outlined,
                            onPressed: () =>
                                _showAssignDialog(context, ref, complaint),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgSecondaryButton(
                            label: 'Add Note',
                            icon: Icons.note_add_outlined,
                            onPressed: () =>
                                _showAddNoteSheet(context, ref, complaint),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            const PgSectionHeader(title: 'Repair & Activity History'),
            const SizedBox(height: AppSpacing.xs),
            if (complaint.repairNotes.isEmpty)
              const PgCard(child: Text('No repair notes recorded yet.'))
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: complaint.repairNotes.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.xs),
                itemBuilder: (context, index) {
                  final entry = complaint.repairNotes[index];
                  return PgCard(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    showShadow: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(entry.authorName, style: textTheme.titleSmall),
                            Text(
                              AppFormatters.relativeDateTime(entry.createdAt),
                              style: textTheme.labelSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(entry.note, style: textTheme.bodySmall),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: textTheme.bodyMedium),
        Text(value, style: textTheme.titleSmall),
      ],
    );
  }
}
