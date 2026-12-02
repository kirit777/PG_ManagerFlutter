import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';

class PropertySelectorCard extends StatelessWidget {
  const PropertySelectorCard({
    required this.properties,
    required this.selectedPropertyId,
    required this.onSelected,
    super.key,
  });

  final List<PgProperty> properties;
  final String? selectedPropertyId;
  final ValueChanged<String?> onSelected;

  PgProperty? get _selectedProperty {
    if (selectedPropertyId == null) return null;
    for (final item in properties) {
      if (item.id == selectedPropertyId) return item;
    }
    return null;
  }

  void _openSelectorSheet(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Select PG Location',
                  style: textTheme.titleLarge?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Filter dashboard, rooms, tenants, and financial metrics',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _LocationOptionTile(
                  title: 'All Locations',
                  subtitle: properties.isEmpty
                      ? 'Combined business overview'
                      : 'Combined across ${properties.length} PG ${properties.length == 1 ? 'location' : 'locations'}',
                  icon: Icons.domain_rounded,
                  isSelected: _selectedProperty == null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    onSelected(null);
                  },
                ),
                if (properties.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: properties.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final prop = properties[index];
                        return _LocationOptionTile(
                          title: prop.name,
                          subtitle: prop.shortLocation,
                          icon: Icons.apartment_rounded,
                          isSelected: _selectedProperty?.id == prop.id,
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onSelected(prop.id);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final active = _selectedProperty;

    return InkWell(
      onTap: () => _openSelectorSheet(context),
      borderRadius: AppRadius.mdAll,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colors.softPurple,
                borderRadius: AppRadius.smAll,
              ),
              child: Icon(
                active == null ? Icons.domain_rounded : Icons.apartment_rounded,
                size: 18,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    active?.name ?? 'All Locations',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  if (active != null)
                    Text(
                      active.shortLocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: colors.textSecondary,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationOptionTile extends StatelessWidget {
  const _LocationOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: isSelected ? colors.softPurple : colors.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(
            color: isSelected ? colors.primary : colors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? colors.primary : colors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: isSelected ? colors.primary : colors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: colors.primary,
              ),
          ],
        ),
      ),
    );
  }
}
