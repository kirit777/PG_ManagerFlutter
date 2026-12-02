import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/locations/providers/location_provider.dart';
import 'package:pg_manager/features/locations/widgets/occupancy_ring_badge.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';
import 'package:url_launcher/url_launcher.dart';

class LocationDetailScreen extends ConsumerWidget {
  const LocationDetailScreen({
    required this.propertyId,
    super.key,
  });

  final String propertyId;

  Future<void> _openGoogleMaps(BuildContext context, PgProperty property) async {
    final launched = await launchUrl(
      property.googleMapsUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      PgFeedback.showWarning(context, 'Unable to open Google Maps.');
    }
  }

  Future<void> _callProperty(BuildContext context, PgProperty property) async {
    final telUri = Uri(scheme: 'tel', path: property.contactNumber);
    final launched = await launchUrl(telUri);
    if (!launched && context.mounted) {
      PgFeedback.showWarning(context, 'Unable to launch phone dialer.');
    }
  }

  Future<void> _confirmArchiveOrDelete(
    BuildContext context,
    WidgetRef ref,
    PgProperty property, {
    required bool canPermanentDelete,
  }) async {
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove PG Location'),
        content: Text(
          'Archive "${property.name}" to hide it from active operations while preserving historical financial records, or permanently delete it if it has no tenants.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('archive'),
            child: const Text('Archive PG'),
          ),
          if (canPermanentDelete)
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop('delete'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(110, 42),
                backgroundColor: AppColors.error,
              ),
              child: const Text('Delete'),
            ),
        ],
      ),
    );

    if (action == null || !context.mounted) return;

    final failure = await ref
        .read(locationMutationControllerProvider)
        .archiveOrDeleteLocation(
          propertyId: property.id,
          permanentDelete: action == 'delete',
        );

    if (!context.mounted) return;
    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    PgFeedback.showSuccess(
      context,
      action == 'delete'
          ? 'PG location deleted.'
          : 'PG location archived successfully.',
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final stats = ref.watch(locationStatsByIdProvider(propertyId));

    if (stats == null) {
      return Scaffold(
        appBar: const PgAppBar(title: 'Location Details'),
        body: PgEmptyState(
          icon: Icons.apartment_rounded,
          title: 'PG Location Not Found',
          message: 'This building may have been archived or removed.',
          actionLabel: 'Back to Locations',
          onAction: () => context.pop(),
        ),
      );
    }

    final property = stats.property;
    final canEdit =
        user?.hasPermission(AppPermission.manageLocations) ?? false;
    final canDelete =
        user?.hasPermission(AppPermission.deleteRecords) ?? false;

    return Scaffold(
      appBar: PgAppBar(
        title: property.name,
        actions: [
          if (canEdit)
            IconButton(
              tooltip: 'Edit PG Location',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push(
                AppRoutes.editLocationPath(property.id),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            PgCard(
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: colors.softPurple,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(
                      Icons.apartment_rounded,
                      color: colors.primary,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          property.name,
                          style: textTheme.titleLarge?.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${property.pgCategory.label} • ${property.totalFloors} ${property.totalFloors == 1 ? 'Floor' : 'Floors'}',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${stats.occupiedBeds} / ${stats.totalBeds} Beds Occupied • ${stats.totalRooms} Rooms',
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  OccupancyRingBadge(ratio: stats.occupancyRatio, size: 52),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: PgSecondaryButton(
                    label: 'Google Maps',
                    icon: Icons.map_outlined,
                    onPressed: () => _openGoogleMaps(context, property),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PgSecondaryButton(
                    label: 'Call Building',
                    icon: Icons.call_outlined,
                    onPressed: () => _callProperty(context, property),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Building Address & Contact',
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Address',
                    value: property.fullAddress,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _DetailRow(
                    icon: Icons.phone_outlined,
                    label: 'Contact Number',
                    value: AppFormatters.phone(property.contactNumber),
                  ),
                  if (property.openingDate != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Opening Date',
                      value: AppFormatters.date(property.openingDate!),
                    ),
                  ],
                  if (property.hasCoordinates) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(
                      icon: Icons.my_location_rounded,
                      label: 'GPS Coordinates',
                      value:
                          '${property.latitude!.toStringAsFixed(4)}, ${property.longitude!.toStringAsFixed(4)}',
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Property Billing & Policy Settings',
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _PolicyLine(
                    label: 'Monthly Rent Billing Date',
                    value: 'Day ${property.billingDayOfMonth} of every month',
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _PolicyLine(
                    label: 'Grace Period',
                    value: '${property.gracePeriodDays} days',
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _PolicyLine(
                    label: 'Late Payment Fee',
                    value: AppFormatters.currency(property.lateFeeAmount),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _PolicyLine(
                    label: 'Tenant Notice Period',
                    value: '${property.noticePeriodDays} days',
                  ),
                  if (property.description != null &&
                      property.description!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    const Divider(),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'House Rules & Notes',
                      style: textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      property.description!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PgPrimaryButton(
              label: 'Filter Dashboard to This PG',
              icon: Icons.dashboard_customize_outlined,
              onPressed: () async {
                await ref
                    .read(selectedPropertyIdProvider.notifier)
                    .selectProperty(property.id);
                if (!context.mounted) return;
                context.go(AppRoutes.home);
              },
            ),
            if (canEdit) ...[
              const SizedBox(height: AppSpacing.sm),
              PgSecondaryButton(
                label: 'Archive or Delete Location',
                icon: Icons.archive_outlined,
                foregroundColor: colors.error,
                onPressed: () => _confirmArchiveOrDelete(
                  context,
                  ref,
                  property,
                  canPermanentDelete: canDelete,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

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
      ],
    );
  }
}

class _PolicyLine extends StatelessWidget {
  const _PolicyLine({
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
