import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/property_occupancy_stats.dart';
import 'package:pg_manager/features/locations/widgets/occupancy_ring_badge.dart';

class PgLocationCard extends StatelessWidget {
  const PgLocationCard({
    required this.stats,
    required this.onTap,
    super.key,
    this.isActiveFilter = false,
  });

  final PropertyOccupancyStats stats;
  final VoidCallback onTap;
  final bool isActiveFilter;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final property = stats.property;

    return PgCard(
      onTap: onTap,
      borderColor: isActiveFilter ? colors.primary : colors.border,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          _PropertyThumbnail(imageUrl: property.imageUrl),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        property.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    if (isActiveFilter) ...[
                      const SizedBox(width: AppSpacing.xxs),
                      const PgStatusBadge(
                        label: 'Active',
                        tone: PgBadgeTone.primary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  property.shortLocation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '${stats.occupiedBeds} / ${stats.totalBeds} Beds',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '• ${property.pgCategory.label}',
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          OccupancyRingBadge(ratio: stats.occupancyRatio),
        ],
      ),
    );
  }
}

class _PropertyThumbnail extends StatelessWidget {
  const _PropertyThumbnail({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final path = imageUrl?.trim();

    Widget? imageWidget;
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        imageWidget = Image.network(
          path,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(colors),
        );
      } else if (!kIsWeb) {
        final file = File(path);
        if (file.existsSync()) {
          imageWidget = Image.file(
            file,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fallback(colors),
          );
        }
      }
    }

    return ClipRRect(
      borderRadius: AppRadius.mdAll,
      child: Container(
        width: 62,
        height: 62,
        color: colors.softPurple,
        child: imageWidget ?? _fallback(colors),
      ),
    );
  }

  Widget _fallback(AppColorScheme colors) {
    return Center(
      child: Icon(
        Icons.apartment_rounded,
        color: colors.primary,
        size: 28,
      ),
    );
  }
}
