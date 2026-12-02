import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';

enum PgBadgeTone {
  primary,
  success,
  warning,
  error,
  neutral,
}

class PgStatusBadge extends StatelessWidget {
  const PgStatusBadge({
    required this.label,
    this.tone = PgBadgeTone.neutral,
    super.key,
  });

  final String label;
  final PgBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final (Color bgColor, Color fgColor) = switch (tone) {
      PgBadgeTone.primary => (colors.softPurple, colors.primary),
      PgBadgeTone.success => (colors.successSoft, colors.success),
      PgBadgeTone.warning => (colors.warningSoft, colors.warning),
      PgBadgeTone.error => (colors.errorSoft, colors.error),
      PgBadgeTone.neutral => (colors.background, colors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.labelSmall?.copyWith(
          color: fgColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class PgFilterOption<T> {
  const PgFilterOption({
    required this.value,
    required this.label,
    this.count,
  });

  final T value;
  final String label;
  final int? count;
}

class PgFilterChipGroup<T> extends StatelessWidget {
  const PgFilterChipGroup({
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    super.key,
  });

  final List<PgFilterOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((option) {
          final isSelected = option.value == selectedValue;
          final displayLabel = option.count != null
              ? '${option.label} (${option.count})'
              : option.label;

          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: InkWell(
              onTap: () => onSelected(option.value),
              borderRadius: AppRadius.pillAll,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? colors.primary : colors.surface,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(
                    color: isSelected ? colors.primary : colors.border,
                  ),
                ),
                child: Text(
                  displayLabel,
                  style: textTheme.labelMedium?.copyWith(
                    color: isSelected ? Colors.white : colors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}