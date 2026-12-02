import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';
import 'package:pg_manager/features/tenants/providers/tenant_provider.dart';
import 'package:pg_manager/features/tenants/widgets/tenant_action_sheets.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';
import 'package:url_launcher/url_launcher.dart';

enum _TenantDetailTab {
  details('Details'),
  documents('Documents'),
  payments('Payments');

  const _TenantDetailTab(this.label);
  final String label;
}

class TenantDetailScreen extends ConsumerStatefulWidget {
  const TenantDetailScreen({
    required this.tenantId,
    super.key,
  });

  final String tenantId;

  @override
  ConsumerState<TenantDetailScreen> createState() => _TenantDetailScreenState();
}

class _TenantDetailScreenState extends ConsumerState<TenantDetailScreen> {
  _TenantDetailTab _activeTab = _TenantDetailTab.details;
  bool _revealIdNumber = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _callTenant(PgTenant tenant) async {
    final uri = Uri(scheme: 'tel', path: tenant.phone);
    final ok = await launchUrl(uri);
    if (!ok && mounted) {
      PgFeedback.showWarning(context, 'Unable to launch phone dialer.');
    }
  }

  Future<void> _whatsAppTenant(PgTenant tenant) async {
    final digits = tenant.phone.replaceAll(RegExp(r'[^\d]'), '');
    final formatted = digits.length == 10 ? '91$digits' : digits;
    final uri = Uri.parse('https://wa.me/$formatted');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      PgFeedback.showWarning(context, 'WhatsApp is not available on this device.');
    }
  }

  void _showMoreActions(
    PgTenant tenant, {
    required bool canManage,
  }) {
    final properties = ref.read(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];
    final allRooms =
        ref.read(roomsWithBedsProvider).valueOrNull ?? const <RoomWithBeds>[];

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canManage)
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit Tenant Profile'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.push(AppRoutes.editTenantPath(tenant.id));
                  },
                ),
              if (canManage && tenant.isActive) ...[
                ListTile(
                  leading: const Icon(Icons.swap_horiz_rounded),
                  title: const Text('Room Transfer'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    showTenantRoomTransferSheet(
                      context: context,
                      ref: ref,
                      tenant: tenant,
                      properties: properties,
                      allRooms: allRooms,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                  ),
                  title: const Text(
                    'Check Out Tenant',
                    style: TextStyle(color: AppColors.error),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    showTenantCheckOutSheet(
                      context: context,
                      ref: ref,
                      tenant: tenant,
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _uploadDocumentForCategory(
    PgTenant tenant,
    TenantDocumentCategory category,
  ) async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final failure =
          await ref.read(tenantMutationControllerProvider).addTenantDocument(
                tenantId: tenant.id,
                category: category,
                title: '${category.label} • ${AppFormatters.date(DateTime.now())}',
                localFilePath: picked.path,
              );

      if (!mounted) return;
      if (failure != null) {
        PgFeedback.showError(context, failure.message);
      } else {
        PgFeedback.showSuccess(
          context,
          '${category.label} uploaded securely.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      PgFeedback.showWarning(context, 'Unable to select document image.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final tenant = ref.watch(tenantByIdProvider(widget.tenantId));

    if (tenant == null) {
      return Scaffold(
        appBar: const PgAppBar(title: 'Tenant Details'),
        body: PgEmptyState(
          icon: Icons.person_off_outlined,
          title: 'Tenant Not Found',
          message: 'This tenant profile could not be loaded.',
          actionLabel: 'Back to Tenants',
          onAction: () => context.pop(),
        ),
      );
    }

    final canManage =
        user?.hasPermission(AppPermission.manageTenants) ?? false;
    final canViewDocs =
        user?.hasPermission(AppPermission.viewSensitiveDocuments) ?? false;

    final statusTone = switch (tenant.status) {
      TenantStatus.active => PgBadgeTone.success,
      TenantStatus.reserved => PgBadgeTone.warning,
      TenantStatus.checkedOut => PgBadgeTone.neutral,
    };

    return Scaffold(
      appBar: PgAppBar(
        title: 'Tenant Details',
        actions: [
          if (canManage)
            IconButton(
              tooltip: 'Edit Tenant',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  context.push(AppRoutes.editTenantPath(tenant.id)),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            PgCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      PgAvatar(
                        name: tenant.fullName,
                        radius: 28,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    tenant.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.titleLarge?.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                PgStatusBadge(
                                  label: tenant.status.label,
                                  tone: statusTone,
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tenant.roomBedLabel,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                            Text(
                              tenant.propertyName,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _TenantQuickActionCard(
                          label: 'Call',
                          icon: Icons.call_outlined,
                          onTap: () => _callTenant(tenant),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _TenantQuickActionCard(
                          label: 'WhatsApp',
                          icon: Icons.chat_bubble_outline_rounded,
                          iconColor: colors.success,
                          onTap: () => _whatsAppTenant(tenant),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _TenantQuickActionCard(
                          label: 'More',
                          icon: Icons.more_horiz_rounded,
                          onTap: () =>
                              _showMoreActions(tenant, canManage: canManage),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: _TenantDetailTab.values.map((tab) {
                final selected = tab == _activeTab;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: tab != _TenantDetailTab.payments
                          ? AppSpacing.xs
                          : 0,
                    ),
                    child: InkWell(
                      onTap: () => setState(() => _activeTab = tab),
                      borderRadius: AppRadius.pillAll,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: selected ? colors.primary : colors.surface,
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(
                            color: selected ? colors.primary : colors.border,
                          ),
                        ),
                        child: Text(
                          tab.label,
                          textAlign: TextAlign.center,
                          style: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? Colors.white
                                : colors.textSecondary,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            switch (_activeTab) {
              _TenantDetailTab.details => _buildDetailsTab(
                  tenant,
                  canViewDocs: canViewDocs,
                ),
              _TenantDetailTab.documents => _buildDocumentsTab(
                  tenant,
                  canManage: canManage,
                  canViewDocs: canViewDocs,
                ),
              _TenantDetailTab.payments => _buildPaymentsTab(tenant),
            },
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsTab(
    PgTenant tenant, {
    required bool canViewDocs,
  }) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final historyAsync = ref.watch(tenantHistoryProvider(tenant.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PgCard(
          child: Column(
            children: [
              _TenantInfoRow(
                icon: Icons.phone_outlined,
                label: 'Phone',
                value: AppFormatters.phone(tenant.phone),
              ),
              const SizedBox(height: AppSpacing.sm),
              _TenantInfoRow(
                icon: Icons.badge_outlined,
                label: 'ID Proof',
                value: canViewDocs && _revealIdNumber
                    ? '${tenant.identityDocType.label} • ${tenant.identityDocNumber}'
                    : '${tenant.identityDocType.label} • ${tenant.maskedIdNumber}',
                trailing: canViewDocs
                    ? IconButton(
                        tooltip: _revealIdNumber ? 'Hide ID' : 'Reveal ID',
                        icon: Icon(
                          _revealIdNumber
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: colors.primary,
                        ),
                        onPressed: () =>
                            setState(() => _revealIdNumber = !_revealIdNumber),
                      )
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              _TenantInfoRow(
                icon: Icons.location_on_outlined,
                label: 'Address',
                value: tenant.permanentAddress,
              ),
              const SizedBox(height: AppSpacing.sm),
              _TenantInfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'Check-in Date',
                value: AppFormatters.date(tenant.joiningDate),
              ),
              const SizedBox(height: AppSpacing.sm),
              _TenantInfoRow(
                icon: Icons.currency_rupee_rounded,
                label: 'Rent',
                value: '${AppFormatters.currency(tenant.monthlyRent)} / month',
              ),
              const SizedBox(height: AppSpacing.sm),
              _TenantInfoRow(
                icon: Icons.shield_outlined,
                label: 'Security Deposit',
                value:
                    '${AppFormatters.currency(tenant.securityDeposit)} (${tenant.depositRefunded ? 'Refunded' : 'Held'})',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        PgCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Emergency & Guardian Contact',
                style: textTheme.titleMedium?.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              _TenantInfoRow(
                icon: Icons.emergency_outlined,
                label: 'Emergency Contact',
                value:
                    '${tenant.emergencyContactName} (${AppFormatters.phone(tenant.emergencyContactPhone)})',
              ),
              if (tenant.guardianName != null) ...[
                const SizedBox(height: AppSpacing.sm),
                _TenantInfoRow(
                  icon: Icons.family_restroom_outlined,
                  label: tenant.guardianRelation ?? 'Guardian',
                  value:
                      '${tenant.guardianName}${tenant.guardianPhone != null ? ' (${AppFormatters.phone(tenant.guardianPhone!)})' : ''}',
                ),
              ],
              if (tenant.agreementNotes != null) ...[
                const SizedBox(height: AppSpacing.sm),
                _TenantInfoRow(
                  icon: Icons.description_outlined,
                  label: 'Agreement Notes',
                  value: tenant.agreementNotes!,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const PgSectionHeader(title: 'Activity History'),
        const SizedBox(height: AppSpacing.xs),
        historyAsync.when(
          loading: () => const PgLoadingState(),
          error: (_, __) => const SizedBox.shrink(),
          data: (entries) {
            if (entries.isEmpty) {
              return const PgCard(
                child: Text('No activity entries recorded yet.'),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: entries.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final entry = entries[index];
                return PgCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  showShadow: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              entry.title,
                              style: textTheme.titleSmall,
                            ),
                          ),
                          Text(
                            AppFormatters.relativeDateTime(entry.createdAt),
                            style: textTheme.labelSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(entry.details, style: textTheme.bodySmall),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildDocumentsTab(
    PgTenant tenant, {
    required bool canManage,
    required bool canViewDocs,
  }) {
    if (!canViewDocs) {
      return const PgCard(
        child: PgEmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Restricted Identity Documents',
          message:
              'Sensitive KYC documents and ID numbers are restricted to authorized owners and property managers.',
        ),
      );
    }

    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final docsAsync = ref.watch(tenantDocumentsProvider(tenant.id));

    final policeTone = switch (tenant.policeVerificationStatus) {
      PoliceVerificationStatus.verified => PgBadgeTone.success,
      PoliceVerificationStatus.submitted => PgBadgeTone.warning,
      PoliceVerificationStatus.rejected => PgBadgeTone.error,
      PoliceVerificationStatus.notStarted => PgBadgeTone.neutral,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PgCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Police Verification',
                    style: textTheme.titleMedium,
                  ),
                  PgStatusBadge(
                    label: tenant.policeVerificationStatus.label,
                    tone: policeTone,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (canManage)
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: PoliceVerificationStatus.values.map((status) {
                    final selected =
                        tenant.policeVerificationStatus == status;
                    return ChoiceChip(
                      label: Text(status.label),
                      selected: selected,
                      selectedColor: colors.softPurple,
                      labelStyle: textTheme.labelMedium?.copyWith(
                        color:
                            selected ? colors.primary : colors.textSecondary,
                      ),
                      onSelected: (_) async {
                        final failure = await ref
                            .read(tenantMutationControllerProvider)
                            .updatePoliceVerification(
                              tenantId: tenant.id,
                              status: status,
                            );
                        if (!mounted) return;
                        if (failure != null) {
                          PgFeedback.showError(context, failure.message);
                        } else {
                          PgFeedback.showSuccess(
                            context,
                            'Police verification marked as ${status.label}.',
                          );
                        }
                      },
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        docsAsync.when(
          loading: () => const PgLoadingState(),
          error: (e, _) => PgErrorState(message: e.toString()),
          data: (docs) {
            final checklistCategories = [
              TenantDocumentCategory.profilePhoto,
              TenantDocumentCategory.identityProof,
              TenantDocumentCategory.policeVerification,
              TenantDocumentCategory.rentalAgreement,
            ];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PgCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KYC & Verification Checklist',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final cat in checklistCategories) ...[
                        _DocumentChecklistRow(
                          category: cat,
                          isUploaded: docs.any((d) => d.category == cat) ||
                              (cat == TenantDocumentCategory.profilePhoto &&
                                  tenant.photoPath != null),
                          onUpload: canManage
                              ? () => _uploadDocumentForCategory(tenant, cat)
                              : null,
                        ),
                        if (cat != checklistCategories.last) const Divider(),
                      ],
                    ],
                  ),
                ),
                if (docs.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  const PgSectionHeader(title: 'Uploaded Private Files'),
                  const SizedBox(height: AppSpacing.xs),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      return PgCard(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: colors.softPurple,
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Icon(
                                Icons.verified_user_outlined,
                                color: colors.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    doc.title,
                                    style: textTheme.titleSmall,
                                  ),
                                  Text(
                                    'Uploaded ${AppFormatters.date(doc.uploadedAt)} • Private Storage',
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const PgStatusBadge(
                              label: 'Secured',
                              tone: PgBadgeTone.success,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildPaymentsTab(PgTenant tenant) {
    final paymentsAsync = ref.watch(tenantPaymentsProvider(tenant.id));
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

    return paymentsAsync.when(
      loading: () => const PgLoadingState(),
      error: (e, _) => PgErrorState(message: e.toString()),
      data: (items) {
        if (items.isEmpty) {
          return const PgCard(
            child: PgEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No Payment Records Yet',
              message:
                  'Monthly rent invoices and collected receipts for this tenant will appear here.',
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final item = items[index];
            return PgCard(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: colors.successSoft,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Icon(
                      Icons.currency_rupee_rounded,
                      color: colors.success,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: textTheme.titleSmall),
                        Text(
                          AppFormatters.date(item.date),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppFormatters.currency(item.amount),
                        style: textTheme.titleSmall?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      PgStatusBadge(
                        label: item.status,
                        tone: PgBadgeTone.success,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _TenantQuickActionCard extends StatelessWidget {
  const _TenantQuickActionCard({
    required this.label,
    required this.icon,
    required this.onTap,
    this.iconColor,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: iconColor ?? colors.primary),
            const SizedBox(height: 4),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TenantInfoRow extends StatelessWidget {
  const _TenantInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colors.softPurple,
            borderRadius: AppRadius.smAll,
          ),
          child: Icon(icon, size: 18, color: colors.primary),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.titleSmall?.copyWith(color: colors.textPrimary),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _DocumentChecklistRow extends StatelessWidget {
  const _DocumentChecklistRow({
    required this.category,
    required this.isUploaded,
    this.onUpload,
  });

  final TenantDocumentCategory category;
  final bool isUploaded;
  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(
            isUploaded
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 20,
            color: isUploaded ? colors.success : colors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              category.label,
              style: textTheme.titleSmall,
            ),
          ),
          if (onUpload != null)
            TextButton(
              onPressed: onUpload,
              child: Text(isUploaded ? 'Replace' : 'Upload'),
            ),
        ],
      ),
    );
  }
}
