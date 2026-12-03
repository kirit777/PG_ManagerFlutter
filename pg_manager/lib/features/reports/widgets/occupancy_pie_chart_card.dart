import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/report_analytics.dart';

class OccupancyPieChartCard extends StatelessWidget {
  const OccupancyPieChartCard({
    required this.summary,
    super.key,
  });

  final ReportAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final hasBeds = summary.totalBeds > 0;

    return PgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Bed Occupancy Distribution',
            style: textTheme.titleMedium?.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              SizedBox(
                width: 130,
                height: 130,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        centerSpaceRadius: 38,
                        sectionsSpace: 2,
                        sections: hasBeds
                            ? [
                                PieChartSectionData(
                                  value: summary.occupiedBeds.toDouble(),
                                  color: colors.success,
                                  radius: 22,
                                  showTitle: false,
                                ),
                                PieChartSectionData(
                                  value: summary.availableBeds.toDouble(),
                                  color: colors.primary,
                                  radius: 22,
                                  showTitle: false,
                                ),
                                if (summary.maintenanceOrReservedBeds > 0)
                                  PieChartSectionData(
                                    value: summary.maintenanceOrReservedBeds
                                        .toDouble(),
                                    color: colors.warning,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                              ]
                            : [
                                PieChartSectionData(
                                  value: 1,
                                  color: colors.border,
                                  radius: 20,
                                  showTitle: false,
                                ),
                              ],
                      ),
                    ),
                    Text(
                      AppFormatters.percentage(summary.occupancyRatio),
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatusRow(
                      color: colors.success,
                      label: 'Occupied Beds',
                      count: summary.occupiedBeds,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _StatusRow(
                      color: colors.primary,
                      label: 'Available Beds',
                      count: summary.availableBeds,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _StatusRow(
                      color: colors.warning,
                      label: 'Reserved / Maint.',
                      count: summary.maintenanceOrReservedBeds,
                    ),
                    const Divider(height: 18),
                    _StatusRow(
                      color: colors.textSecondary,
                      label: 'Total Capacity',
                      count: summary.totalBeds,
                      bold: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.color,
    required this.label,
    required this.count,
    this.bold = false,
  });

  final Color color;
  final String label;
  final int count;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            label,
            style: bold ? textTheme.titleSmall : textTheme.bodySmall,
          ),
        ),
        Text(
          '$count',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
