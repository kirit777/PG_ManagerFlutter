import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_visitor.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/features/visitors/providers/visitor_provider.dart';

class VisitorsScreen extends ConsumerWidget {
  const VisitorsScreen({super.key});

  Future<void> _showLogVisitorSheet(
    BuildContext context,
    WidgetRef ref,
    List<PgProperty> properties,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final roomController = TextEditingController();
    final hostController = TextEditingController();
    final notesController = TextEditingController();

    String? selectedPropId =
        ref.read(selectedPropertyIdProvider) ?? properties.first.id;
    var selectedPurpose = VisitorPurpose.guest;
    var isSaving = false;

    await showModalBottomSheet<void>(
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
                      Text('Log Visitor Entry', style: textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        initialValue: selectedPropId,
                        items: properties
                            .map(
                              (p) => DropdownMenuItem<String>(
                                value: p.id,
                                child: Text(p.name),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setModalState(() => selectedPropId = val),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Visitor Full Name',
                        controller: nameController,
                        hintText: 'Vikram Singh',
                        validator: (v) => AppValidators.requiredField(
                          v,
                          fieldName: 'Visitor name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Mobile Number',
                        controller: phoneController,
                        hintText: '9876543210',
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        validator: AppValidators.mobileNumber,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: VisitorPurpose.values.map((purpose) {
                          final selected = selectedPurpose == purpose;
                          return ChoiceChip(
                            label: Text(purpose.label),
                            selected: selected,
                            selectedColor: colors.softPurple,
                            labelStyle: textTheme.labelMedium?.copyWith(
                              color: selected
                                  ? colors.primary
                                  : colors.textSecondary,
                            ),
                            onSelected: (_) =>
                                setModalState(() => selectedPurpose = purpose),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: PgTextField(
                              label: 'Room # (Optional)',
                              controller: roomController,
                              hintText: '101',
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: PgTextField(
                              label: 'Meeting Tenant (Optional)',
                              controller: hostController,
                              hintText: 'Aarav Patel',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Gate Notes (Optional)',
                        controller: notesController,
                        hintText: 'Vehicle number or parcel details...',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PgPrimaryButton(
                        label: 'Record Check-In',
                        isLoading: isSaving,
                        onPressed: () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          final user = ref.read(currentUserProvider);
                          if (user == null || selectedPropId == null) return;

                          final prop = properties.firstWhere(
                            (p) => p.id == selectedPropId,
                            orElse: () => properties.first,
                          );

                          setModalState(() => isSaving = true);
                          final now = DateTime.now();
                          final visitor = PgVisitor(
                            id: '',
                            businessId: user.businessId,
                            propertyId: prop.id,
                            propertyName: prop.name,
                            visitorName: nameController.text.trim(),
                            visitorPhone: phoneController.text.trim(),
                            purpose: selectedPurpose,
                            roomNumber: roomController.text.trim(),
                            hostTenantName: hostController.text.trim(),
                            notes: notesController.text.trim(),
                            checkInTime: now,
                            loggedBy: user.fullName,
                            createdAt: now,
                            updatedAt: now,
                          );

                          final failure = await ref
                              .read(visitorMutationControllerProvider)
                              .logVisitorEntry(visitor);

                          if (!sheetContext.mounted) return;
                          setModalState(() => isSaving = false);

                          if (failure != null) {
                            PgFeedback.showError(sheetContext, failure.message);
                            return;
                          }
                          Navigator.of(sheetContext).pop();
                          PgFeedback.showSuccess(
                            context,
                            '${visitor.visitorName} checked in.',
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final canManage =
        user?.hasPermission(AppPermission.manageNoticesAndVisitors) ?? false;

    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
    final activeFilter = ref.watch(visitorListFilterProvider);
    final allVisitors =
        ref.watch(visitorsProvider).valueOrNull ?? const <PgVisitor>[];
    final filteredAsync = ref.watch(filteredVisitorsProvider);

    return Scaffold(
      appBar: PgAppBar(title: context.tr('visitor_register')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xxs,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PropertySelectorCard(
                    properties: properties,
                    selectedPropertyId: selectedPropertyId,
                    onSelected: (id) => ref
                        .read(selectedPropertyIdProvider.notifier)
                        .selectProperty(id),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  PgFilterChipGroup<VisitorListFilter>(
                    options: [
                      PgFilterOption(
                        value: VisitorListFilter.inside,
                        label: 'Inside PG',
                        count: allVisitors.where((v) => v.isInside).length,
                      ),
                      PgFilterOption(
                        value: VisitorListFilter.checkedOut,
                        label: 'Checked Out',
                        count: allVisitors.where((v) => !v.isInside).length,
                      ),
                      PgFilterOption(
                        value: VisitorListFilter.all,
                        label: 'All',
                        count: allVisitors.length,
                      ),
                    ],
                    selectedValue: activeFilter,
                    onSelected: (val) =>
                        ref.read(visitorListFilterProvider.notifier).state = val,
                  ),
                ],
              ),
            ),
            Expanded(
              child: filteredAsync.when(
                loading: () =>
                    const PgLoadingState(message: 'Loading visitor logs...'),
                error: (e, _) => PgErrorState(message: e.toString()),
                data: (items) {
                  if (items.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.how_to_reg_outlined,
                      title: 'No Visitor Entries',
                      message:
                          'Record guest visits, family visits, and deliveries with check-in and check-out timestamps.',
                      actionLabel: canManage && properties.isNotEmpty
                          ? '+ Log Visitor'
                          : null,
                      onAction: canManage && properties.isNotEmpty
                          ? () => _showLogVisitorSheet(context, ref, properties)
                          : null,
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.xxs,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    itemCount: items.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final v = items[index];
                      return PgCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            PgAvatar(name: v.visitorName, radius: 22),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    v.visitorName,
                                    style: textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${v.purpose.label} • ${v.propertyName}${v.roomNumber != null ? ' (Room ${v.roomNumber})' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'In: ${AppFormatters.relativeDateTime(v.checkInTime)}${v.checkOutTime != null ? ' • Out: ${AppFormatters.relativeDateTime(v.checkOutTime!)}' : ''}',
                                    style: textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                            if (v.isInside && canManage)
                              TextButton(
                                onPressed: () async {
                                  await ref
                                      .read(visitorMutationControllerProvider)
                                      .markVisitorCheckOut(v.id);
                                  if (!context.mounted) return;
                                  PgFeedback.showSuccess(
                                    context,
                                    '${v.visitorName} checked out.',
                                  );
                                },
                                child: const Text('Check Out'),
                              )
                            else
                              PgStatusBadge(
                                label: v.isInside ? 'Inside' : 'Exited',
                                tone: v.isInside
                                    ? PgBadgeTone.warning
                                    : PgBadgeTone.neutral,
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            if (canManage && properties.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: PgPrimaryButton(
                  label: '+ Log Visitor Entry',
                  onPressed: () =>
                      _showLogVisitorSheet(context, ref, properties),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
