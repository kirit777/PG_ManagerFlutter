import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/report_analytics.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/features/reports/providers/report_provider.dart';
import 'package:pg_manager/features/reports/services/report_export_service.dart';
import 'package:pg_manager/features/reports/widgets/occupancy_pie_chart_card.dart';
import 'package:pg_manager/features/reports/widgets/revenue_expense_bar_chart.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);

    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
    final selectedPeriod = ref.watch(selectedReportPeriodProvider);
    final analyticsAsync = ref.watch(reportAnalyticsProvider);

    var selectedLocationName = 'All Locations';
    if (selectedPropertyId != null) {
      for (final p in properties) {
        if (p.id == selectedPropertyId) {
          selectedLocationName = p.name;
          break;
        }
      }
    }

    return Scaffold(
      appBar: PgAppBar(title: context.tr('reports_analytics')),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            PropertySelectorCard(
              properties: properties,
              selectedPropertyId: selectedPropertyId,
              onSelected: (id) {
                ref
                    .read(selectedPropertyIdProvider.notifier)
                    .selectProperty(id);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            PgFilterChipGroup<ReportPeriod>(
              options: ReportPeriod.values
                  .map((p) => PgFilterOption(value: p, label: p.label))
                  .toList(),
              selectedValue: selectedPeriod,
              onSelected: (period) =>
                  ref.read(selectedReportPeriodProvider.notifier).state = period,
            ),
            const SizedBox(height: AppSpacing.md),
            analyticsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: PgLoadingState(
                  message: 'Generating financial and occupancy analytics...',
                ),
              ),
              error: (e, _) => PgErrorState(
                message: e.toString().replaceFirst('Exception: ', ''),
                onRetry: () => ref.invalidate(reportAnalyticsProvider),
              ),
              data: (summary) {
                final businessName = user?.businessName ?? 'PG Manager';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: PgMetricTile(
                            label: 'Revenue Collected',
                            value: AppFormatters.currency(
                              summary.totalRevenueCollected,
                            ),
                            icon: Icons.trending_up_rounded,
                            tone: PgBadgeTone.success,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgMetricTile(
                            label: 'Total Outflow',
                            value: AppFormatters.currency(summary.totalOutflow),
                            icon: Icons.trending_down_rounded,
                            tone: PgBadgeTone.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: PgMetricTile(
                            label: 'Net Operating Profit',
                            value: AppFormatters.currency(
                              summary.netOperatingProfit,
                            ),
                            icon: Icons.account_balance_outlined,
                            tone: summary.netOperatingProfit >= 0
                                ? PgBadgeTone.primary
                                : PgBadgeTone.error,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgMetricTile(
                            label: 'Pending Dues',
                            value: AppFormatters.currency(
                              summary.totalPendingDues,
                            ),
                            icon: Icons.warning_amber_rounded,
                            tone: PgBadgeTone.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (summary.monthlyTrend.isNotEmpty) ...[
                      RevenueExpenseBarChart(points: summary.monthlyTrend),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    OccupancyPieChartCard(summary: summary),
                    const SizedBox(height: AppSpacing.md),
                    if (summary.propertyBreakdown.isNotEmpty) ...[
                      const PgSectionHeader(
                        title: 'Property-Wise Profit & Loss',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: summary.propertyBreakdown.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, index) {
                          final row = summary.propertyBreakdown[index];
                          return PgCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        row.propertyName,
                                        style: textTheme.titleMedium,
                                      ),
                                    ),
                                    PgStatusBadge(
                                      label:
                                          '${AppFormatters.percentage(row.occupancyRatio)} Full',
                                      tone: PgBadgeTone.primary,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Revenue: ${AppFormatters.currency(row.revenueCollected)} • Outflow: ${AppFormatters.currency(row.totalOutflow)}',
                                  style: textTheme.bodySmall,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Net Profit: ${AppFormatters.currency(row.netProfit)}',
                                  style: textTheme.titleSmall?.copyWith(
                                    color: row.netProfit >= 0
                                        ? colors.success
                                        : colors.error,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: PgPrimaryButton(
                            label: 'Export PDF',
                            icon: Icons.picture_as_pdf_outlined,
                            onPressed: () => ReportExportService.sharePdfReport(
                              businessName: businessName,
                              locationLabel: selectedLocationName,
                              summary: summary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgSecondaryButton(
                            label: 'Export Excel / CSV',
                            icon: Icons.table_chart_outlined,
                            onPressed: () => ReportExportService.shareCsvReport(
                              businessName: businessName,
                              summary: summary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
