import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/features/expenses/providers/expense_provider.dart';
import 'package:pg_manager/features/payments/providers/rent_provider.dart';
import 'package:pg_manager/features/payments/services/receipt_pdf_service.dart';
import 'package:pg_manager/features/payments/widgets/collect_rent_sheet.dart';
import 'package:pg_manager/features/payments/widgets/rent_record_card.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';
import 'package:url_launcher/url_launcher.dart';

enum _FinanceSegment {
  rentDues('Rent & Dues'),
  expenses('Expenses'),
  paymentHistory('Receipts');

  const _FinanceSegment(this.label);
  final String label;
}

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  final TextEditingController _searchController = TextEditingController();
  _FinanceSegment _segment = _FinanceSegment.rentDues;
  bool _isGenerating = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatBillingMonthLabel(String monthKey) {
    final parts = monthKey.split('-');
    final y = int.tryParse(parts.first) ?? DateTime.now().year;
    final m = parts.length > 1
        ? (int.tryParse(parts[1]) ?? DateTime.now().month)
        : DateTime.now().month;
    return AppFormatters.monthYear(DateTime(y, m, 1));
  }

  Future<void> _generateMonthlyRent() async {
    setState(() => _isGenerating = true);
    final (count, failure) =
        await ref.read(rentMutationControllerProvider).generateMonthlyRent();

    if (!mounted) return;
    setState(() => _isGenerating = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    if ((count ?? 0) == 0) {
      PgFeedback.showWarning(
        context,
        'Rent records for all active tenants are already generated for this month.',
      );
    } else {
      PgFeedback.showSuccess(
        context,
        'Generated $count monthly rent ${count == 1 ? 'invoice' : 'invoices'}.',
      );
    }
  }

  Future<void> _sendWhatsAppReminder(
    RentRecord record,
    String businessName,
  ) async {
    final digits = record.tenantPhone.replaceAll(RegExp(r'[^\d]'), '');
    final phone = digits.length == 10 ? '91$digits' : digits;
    final text = Uri.encodeComponent(
      'Hello ${record.tenantName}, this is a rent reminder from $businessName (${record.propertyName}, ${record.roomBedLabel}). '
      'Pending rent for ${record.billingMonth} is ${AppFormatters.currency(record.dueAmount)}. Please pay at your earliest convenience.',
    );
    final uri = Uri.parse('https://wa.me/$phone?text=$text');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      PgFeedback.showWarning(
        context,
        'WhatsApp could not be opened on this device.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final canCollect =
        user?.hasPermission(AppPermission.collectRentAndPayments) ?? false;
    final canManageExpenses =
        user?.hasPermission(AppPermission.manageExpenses) ?? false;

    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
    final billingMonth = ref.watch(selectedBillingMonthProvider);
    final activeFilter = ref.watch(rentStatusFilterProvider);
    final summary = ref.watch(rentSummaryProvider);
    final expenseSummary = ref.watch(expenseSummaryProvider);
    final allRecordsAsync = ref.watch(rentRecordsProvider);
    final filteredRecordsAsync = ref.watch(filteredRentRecordsProvider);
    final transactionsAsync = ref.watch(paymentTransactionsProvider);
    final filteredExpensesAsync = ref.watch(filteredExpensesProvider);

    final allRecords = allRecordsAsync.valueOrNull ?? const <RentRecord>[];

    return Scaffold(
      appBar: PgAppBar(
        title: context.tr('rent_finance'),
        showBackButton: false,
      ),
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
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadius.pillAll,
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: _FinanceSegment.values.map((seg) {
                  final selected = seg == _segment;
                  return Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _segment = seg),
                      borderRadius: AppRadius.pillAll,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: selected ? colors.primary : Colors.transparent,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          seg.label,
                          textAlign: TextAlign.center,
                          style: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? Colors.white
                                : colors.textSecondary,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            PgCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Previous Month',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => ref
                        .read(selectedBillingMonthProvider.notifier)
                        .previousMonth(),
                  ),
                  Expanded(
                    child: Text(
                      _formatBillingMonthLabel(billingMonth),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next Month',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => ref
                        .read(selectedBillingMonthProvider.notifier)
                        .nextMonth(),
                  ),
                  if (_segment == _FinanceSegment.rentDues && canCollect) ...[
                    const SizedBox(width: AppSpacing.xxs),
                    PgPrimaryButton(
                      label: 'Generate',
                      icon: Icons.auto_awesome_outlined,
                      expanded: false,
                      isLoading: _isGenerating,
                      onPressed: _generateMonthlyRent,
                    ),
                  ],
                  if (_segment == _FinanceSegment.expenses &&
                      canManageExpenses &&
                      properties.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.xxs),
                    PgPrimaryButton(
                      label: '+ Expense',
                      expanded: false,
                      onPressed: () => context.push(AppRoutes.addExpense),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_segment == _FinanceSegment.rentDues) ...[
              Row(
                children: [
                  Expanded(
                    child: PgMetricTile(
                      label: 'Collected',
                      value: AppFormatters.currency(summary.totalCollected),
                      icon: Icons.check_circle_outline_rounded,
                      tone: PgBadgeTone.success,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: PgMetricTile(
                      label: 'Pending Dues',
                      value: AppFormatters.currency(summary.totalPending),
                      icon: Icons.pending_actions_rounded,
                      tone: PgBadgeTone.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              PgSearchField(
                controller: _searchController,
                hintText: 'Search tenant or room...',
                onChanged: (val) =>
                    ref.read(rentSearchQueryProvider.notifier).state = val,
              ),
              const SizedBox(height: AppSpacing.sm),
              PgFilterChipGroup<RentStatusFilter>(
                options: [
                  PgFilterOption(
                    value: RentStatusFilter.all,
                    label: 'All',
                    count: allRecords.length,
                  ),
                  PgFilterOption(
                    value: RentStatusFilter.paid,
                    label: 'Paid',
                    count: allRecords
                        .where((r) => r.status == RentStatus.paid)
                        .length,
                  ),
                  PgFilterOption(
                    value: RentStatusFilter.partiallyPaid,
                    label: 'Partial',
                    count: allRecords
                        .where((r) => r.status == RentStatus.partiallyPaid)
                        .length,
                  ),
                  PgFilterOption(
                    value: RentStatusFilter.pending,
                    label: 'Pending',
                    count: allRecords
                        .where((r) => r.status == RentStatus.pending)
                        .length,
                  ),
                  PgFilterOption(
                    value: RentStatusFilter.overdue,
                    label: 'Overdue',
                    count: allRecords
                        .where((r) => r.status == RentStatus.overdue)
                        .length,
                  ),
                ],
                selectedValue: activeFilter,
                onSelected: (val) =>
                    ref.read(rentStatusFilterProvider.notifier).state = val,
              ),
              const SizedBox(height: AppSpacing.md),
              filteredRecordsAsync.when(
                loading: () => const PgLoadingState(
                  message: 'Loading monthly rent ledger...',
                ),
                error: (e, _) => PgErrorState(
                  message: e.toString().replaceFirst('Exception: ', ''),
                  onRetry: () => ref.invalidate(rentRecordsProvider),
                ),
                data: (records) {
                  if (allRecords.isEmpty) {
                    return PgCard(
                      child: PgEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No Rent Generated for This Month',
                        message:
                            'Tap Generate above to automatically create monthly rent invoices for all active tenants.',
                        actionLabel:
                            canCollect ? 'Generate Monthly Rent' : null,
                        onAction: canCollect ? _generateMonthlyRent : null,
                      ),
                    );
                  }

                  if (records.isEmpty) {
                    return const PgCard(
                      child: PgEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No Matching Rent Records',
                        message:
                            'Adjust your search or status filter to see more records.',
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: records.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final record = records[index];
                      return RentRecordCard(
                        record: record,
                        canCollect: canCollect,
                        showPropertyName: selectedPropertyId == null,
                        onCollect: () => showCollectRentBottomSheet(
                          context: context,
                          ref: ref,
                          record: record,
                        ),
                        onAdjustCharges: () => showAdjustRentChargesBottomSheet(
                          context: context,
                          ref: ref,
                          record: record,
                        ),
                        onWhatsAppReminder: () => _sendWhatsAppReminder(
                          record,
                          user?.businessName ?? 'PG Manager',
                        ),
                        onShareReceipt: () => ReceiptPdfService.shareReceipt(
                          businessName: user?.businessName ?? 'PG Manager',
                          record: record,
                        ),
                      );
                    },
                  );
                },
              ),
            ] else if (_segment == _FinanceSegment.expenses) ...[
              Row(
                children: [
                  Expanded(
                    child: PgMetricTile(
                      label: 'Monthly Expenses',
                      value:
                          AppFormatters.currency(expenseSummary.totalExpenses),
                      icon: Icons.receipt_long_outlined,
                      tone: PgBadgeTone.warning,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: PgMetricTile(
                      label: 'Net Operating',
                      value: AppFormatters.currency(
                        summary.totalCollected - expenseSummary.totalExpenses,
                      ),
                      icon: Icons.account_balance_outlined,
                      tone: summary.totalCollected >=
                              expenseSummary.totalExpenses
                          ? PgBadgeTone.success
                          : PgBadgeTone.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              filteredExpensesAsync.when(
                loading: () =>
                    const PgLoadingState(message: 'Loading expenses...'),
                error: (e, _) => PgErrorState(message: e.toString()),
                data: (expenses) {
                  if (expenses.isEmpty) {
                    return PgCard(
                      child: PgEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No Expenses Recorded This Month',
                        message:
                            'Track electricity, water, internet, food, maintenance, and property expenses here.',
                        actionLabel:
                            canManageExpenses && properties.isNotEmpty
                                ? '+ Add Expense'
                                : null,
                        onAction: canManageExpenses && properties.isNotEmpty
                            ? () => context.push(AppRoutes.addExpense)
                            : null,
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: expenses.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final exp = expenses[index];
                      return PgCard(
                        onTap: canManageExpenses
                            ? () => context.push(
                                  AppRoutes.editExpensePath(exp.id),
                                )
                            : null,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: colors.warningSoft,
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Icon(
                                Icons.receipt_long_outlined,
                                color: colors.warning,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(exp.title, style: textTheme.titleSmall),
                                  Text(
                                    '${exp.category.label} • ${exp.propertyName} • ${AppFormatters.date(exp.expenseDate)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              AppFormatters.currency(exp.amount),
                              style: textTheme.titleSmall?.copyWith(
                                color: colors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ] else ...[
              transactionsAsync.when(
                loading: () => const PgLoadingState(
                  message: 'Loading payment receipts...',
                ),
                error: (e, _) => PgErrorState(message: e.toString()),
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return PgCard(
                      child: PgEmptyState(
                        icon: Icons.payments_outlined,
                        title: 'No Payment Receipts Yet',
                        message:
                            'Collected rent payments and downloadable PDF receipts will appear here.',
                        actionLabel: 'Back to Rent & Dues',
                        onAction: () => setState(
                          () => _segment = _FinanceSegment.rentDues,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: transactions.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final tx = transactions[index];
                      return PgCard(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: colors.successSoft,
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Icon(
                                Icons.check_circle_outline_rounded,
                                color: colors.success,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.tenantName,
                                    style: textTheme.titleSmall,
                                  ),
                                  Text(
                                    'Room ${tx.roomNumber} • ${tx.method.label} • ${AppFormatters.date(tx.paymentDate)}',
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              AppFormatters.currency(tx.amount),
                              style: textTheme.titleSmall?.copyWith(
                                color: colors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PgSecondaryButton(
              label: 'View Tenant Directory',
              icon: Icons.people_outline_rounded,
              onPressed: () => context.go(AppRoutes.tenants),
            ),
          ],
        ),
      ),
    );
  }
}
