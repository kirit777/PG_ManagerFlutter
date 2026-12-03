import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_notice.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/features/notices/providers/notice_provider.dart';
import 'package:share_plus/share_plus.dart';

class NoticesScreen extends ConsumerWidget {
  const NoticesScreen({super.key});

  Future<void> _showPublishSheet(
    BuildContext context,
    WidgetRef ref,
    List<PgProperty> properties, {
    PgNotice? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: existing?.title ?? '');
    final messageController =
        TextEditingController(text: existing?.message ?? '');
    var selectedCategory = existing?.category ?? NoticeCategory.general;
    String? selectedPropId = existing?.propertyId;
    var isPinned = existing?.isPinned ?? false;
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
                      Text(
                        existing == null ? 'Publish Notice' : 'Edit Notice',
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text('Target Audience', style: textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.xs),
                      DropdownButtonFormField<String?>(
                        initialValue: selectedPropId,
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('All PG Locations'),
                          ),
                          ...properties.map(
                            (p) => DropdownMenuItem<String?>(
                              value: p.id,
                              child: Text(p.name),
                            ),
                          ),
                        ],
                        onChanged: (val) =>
                            setModalState(() => selectedPropId = val),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: NoticeCategory.values.map((cat) {
                          final selected = selectedCategory == cat;
                          return ChoiceChip(
                            label: Text(cat.label),
                            selected: selected,
                            selectedColor: colors.softPurple,
                            labelStyle: textTheme.labelMedium?.copyWith(
                              color: selected
                                  ? colors.primary
                                  : colors.textSecondary,
                            ),
                            onSelected: (_) =>
                                setModalState(() => selectedCategory = cat),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Notice Title',
                        controller: titleController,
                        hintText: 'Monthly Water Tank Cleaning',
                        validator: (v) => AppValidators.requiredField(
                          v,
                          fieldName: 'Notice title',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Announcement Message',
                        controller: messageController,
                        hintText: 'Details and timings for residents...',
                        maxLines: 3,
                        validator: (v) => AppValidators.requiredField(
                          v,
                          fieldName: 'Message',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Pin Notice to Top',
                          style: textTheme.titleSmall,
                        ),
                        value: isPinned,
                        activeTrackColor: colors.primary,
                        onChanged: (val) =>
                            setModalState(() => isPinned = val),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgPrimaryButton(
                        label: existing == null
                            ? 'Publish Announcement'
                            : 'Save Notice',
                        isLoading: isSaving,
                        onPressed: () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          final user = ref.read(currentUserProvider);
                          if (user == null) return;

                          var propName = 'All Locations';
                          if (selectedPropId != null) {
                            for (final p in properties) {
                              if (p.id == selectedPropId) {
                                propName = p.name;
                                break;
                              }
                            }
                          }

                          setModalState(() => isSaving = true);
                          final now = DateTime.now();
                          final notice = PgNotice(
                            id: existing?.id ?? '',
                            businessId: user.businessId,
                            propertyId: selectedPropId,
                            propertyName: propName,
                            title: titleController.text.trim(),
                            message: messageController.text.trim(),
                            category: selectedCategory,
                            isPinned: isPinned,
                            publishedBy: user.fullName,
                            createdAt: existing?.createdAt ?? now,
                            updatedAt: now,
                          );

                          final failure = await ref
                              .read(noticeMutationControllerProvider)
                              .saveNotice(notice);

                          if (!sheetContext.mounted) return;
                          setModalState(() => isSaving = false);

                          if (failure != null) {
                            PgFeedback.showError(sheetContext, failure.message);
                            return;
                          }
                          Navigator.of(sheetContext).pop();
                          PgFeedback.showSuccess(
                            context,
                            'Notice published successfully.',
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
    final noticesAsync = ref.watch(noticesProvider);

    return Scaffold(
      appBar: PgAppBar(title: context.tr('notices_announcements')),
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
              child: PropertySelectorCard(
                properties: properties,
                selectedPropertyId: selectedPropertyId,
                onSelected: (id) => ref
                    .read(selectedPropertyIdProvider.notifier)
                    .selectProperty(id),
              ),
            ),
            Expanded(
              child: noticesAsync.when(
                loading: () =>
                    const PgLoadingState(message: 'Loading notices...'),
                error: (e, _) => PgErrorState(message: e.toString()),
                data: (items) {
                  if (items.isEmpty) {
                    return PgEmptyState(
                      icon: Icons.campaign_outlined,
                      title: 'No Announcements Yet',
                      message:
                          'Broadcast important rules, maintenance schedules, or rent reminders to your PG tenants.',
                      actionLabel: canManage ? '+ Publish Notice' : null,
                      onAction: canManage
                          ? () => _showPublishSheet(context, ref, properties)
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
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final notice = items[index];
                      return PgCard(
                        borderColor:
                            notice.isPinned ? colors.primary : colors.border,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    notice.title,
                                    style: textTheme.titleMedium,
                                  ),
                                ),
                                PgStatusBadge(
                                  label: notice.category.label,
                                  tone: notice.isPinned
                                      ? PgBadgeTone.primary
                                      : PgBadgeTone.neutral,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${notice.propertyName} • ${AppFormatters.relativeDateTime(notice.createdAt)}',
                              style: textTheme.labelSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              notice.message,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  icon: const Icon(Icons.share_outlined, size: 16),
                                  label: const Text('Share'),
                                  onPressed: () {
                                    Share.share(
                                      '${notice.title} (${notice.propertyName})\n\n${notice.message}',
                                    );
                                  },
                                ),
                                if (canManage) ...[
                                  TextButton(
                                    onPressed: () => _showPublishSheet(
                                      context,
                                      ref,
                                      properties,
                                      existing: notice,
                                    ),
                                    child: const Text('Edit'),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      await ref
                                          .read(noticeMutationControllerProvider)
                                          .deleteNotice(notice.id);
                                    },
                                    child: Text(
                                      'Delete',
                                      style: TextStyle(color: colors.error),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            if (canManage)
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
                  label: '+ Publish Notice',
                  onPressed: () =>
                      _showPublishSheet(context, ref, properties),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
