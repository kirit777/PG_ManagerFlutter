import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/datasources/rent_local_datasource.dart';
import 'package:pg_manager/data/repositories/rent_repository_impl.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/domain/repositories/rent_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/tenants/providers/tenant_provider.dart';

enum RentStatusFilter {
  all('All'),
  paid('Paid'),
  partiallyPaid('Partial'),
  pending('Pending'),
  overdue('Overdue');

  const RentStatusFilter(this.label);
  final String label;
}

final rentLocalDataSourceProvider = Provider<RentLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return RentLocalDataSource(cacheService);
});

final rentRepositoryProvider = Provider<RentRepository>((ref) {
  final localDataSource = ref.watch(rentLocalDataSourceProvider);
  return RentRepositoryImpl(localDataSource: localDataSource);
});

final selectedBillingMonthProvider =
    NotifierProvider<SelectedBillingMonthNotifier, String>(
  SelectedBillingMonthNotifier.new,
);

class SelectedBillingMonthNotifier extends Notifier<String> {
  @override
  String build() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  void previousMonth() {
    final dt = _parseMonth(state);
    final prev = DateTime(dt.year, dt.month - 1, 1);
    state = '${prev.year}-${prev.month.toString().padLeft(2, '0')}';
  }

  void nextMonth() {
    final dt = _parseMonth(state);
    final next = DateTime(dt.year, dt.month + 1, 1);
    state = '${next.year}-${next.month.toString().padLeft(2, '0')}';
  }

  static DateTime _parseMonth(String monthKey) {
    final parts = monthKey.split('-');
    final y = int.tryParse(parts.first) ?? DateTime.now().year;
    final m = parts.length > 1
        ? (int.tryParse(parts[1]) ?? DateTime.now().month)
        : DateTime.now().month;
    return DateTime(y, m, 1);
  }
}

final rentStatusFilterProvider =
    StateProvider<RentStatusFilter>((ref) => RentStatusFilter.all);

final rentSearchQueryProvider = StateProvider<String>((ref) => '');

final rentRecordsProvider = FutureProvider<List<RentRecord>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <RentRecord>[];

  final propertyId = ref.watch(selectedPropertyIdProvider);
  final billingMonth = ref.watch(selectedBillingMonthProvider);
  final repository = ref.watch(rentRepositoryProvider);

  final result = await repository.getRentRecords(
    user: user,
    propertyId: propertyId,
    billingMonth: billingMonth,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final filteredRentRecordsProvider =
    Provider<AsyncValue<List<RentRecord>>>((ref) {
  final recordsAsync = ref.watch(rentRecordsProvider);
  final filter = ref.watch(rentStatusFilterProvider);
  final query = ref.watch(rentSearchQueryProvider).trim().toLowerCase();

  return recordsAsync.whenData((items) {
    return items.where((r) {
      final matchesStatus = switch (filter) {
        RentStatusFilter.all => true,
        RentStatusFilter.paid => r.status == RentStatus.paid,
        RentStatusFilter.partiallyPaid => r.status == RentStatus.partiallyPaid,
        RentStatusFilter.pending => r.status == RentStatus.pending,
        RentStatusFilter.overdue => r.status == RentStatus.overdue,
      };
      if (!matchesStatus) return false;
      if (query.isEmpty) return true;

      return r.tenantName.toLowerCase().contains(query) ||
          r.roomNumber.toLowerCase().contains(query) ||
          r.propertyName.toLowerCase().contains(query);
    }).toList();
  });
});

final rentSummaryProvider = Provider<RentOverviewSummary>((ref) {
  final records = ref.watch(rentRecordsProvider).valueOrNull ?? const [];
  if (records.isEmpty) return const RentOverviewSummary.empty();

  double totalBilled = 0;
  double totalCollected = 0;
  double totalPending = 0;
  var paidCount = 0;
  var overdueCount = 0;

  for (final r in records) {
    totalBilled += r.netPayable;
    totalCollected += r.paidAmount;
    totalPending += r.dueAmount;
    if (r.status == RentStatus.paid) paidCount += 1;
    if (r.status == RentStatus.overdue) overdueCount += 1;
  }

  return RentOverviewSummary(
    totalBilled: totalBilled,
    totalCollected: totalCollected,
    totalPending: totalPending,
    paidCount: paidCount,
    overdueCount: overdueCount,
  );
});

final paymentTransactionsProvider =
    FutureProvider<List<PaymentTransaction>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PaymentTransaction>[];

  final propertyId = ref.watch(selectedPropertyIdProvider);
  final repository = ref.watch(rentRepositoryProvider);
  final result = await repository.getPaymentTransactions(
    user: user,
    propertyId: propertyId,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final rentMutationControllerProvider =
    Provider<RentMutationController>((ref) {
  return RentMutationController(ref);
});

class RentMutationController {
  RentMutationController(this._ref);

  final Ref _ref;

  Future<(int?, Failure?)> generateMonthlyRent() async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return (null, const AuthFailure(message: 'Session expired.'));
    }

    final billingMonth = _ref.read(selectedBillingMonthProvider);
    final propertyId = _ref.read(selectedPropertyIdProvider);
    final repository = _ref.read(rentRepositoryProvider);

    final result = await repository.generateMonthlyRent(
      user: user,
      billingMonth: billingMonth,
      propertyId: propertyId,
    );

    return result.when(
      success: (count) {
        _syncAll();
        return (count, null);
      },
      failure: (failure) => (null, failure),
    );
  }

  Future<Failure?> applyAdjustments({
    required String rentRecordId,
    required double discountAmount,
    required double lateFeeAmount,
    String? notes,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(rentRepositoryProvider);
    final result = await repository.applyAdjustments(
      user: user,
      rentRecordId: rentRecordId,
      discountAmount: discountAmount,
      lateFeeAmount: lateFeeAmount,
      notes: notes,
    );

    return result.when(
      success: (updated) {
        _syncAll(tenantId: updated.tenantId);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> collectPayment({
    required String rentRecordId,
    required double amount,
    required PaymentMethod method,
    required DateTime paymentDate,
    bool isAdvancePayment = false,
    String? referenceNumber,
    String? notes,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(rentRepositoryProvider);
    final result = await repository.collectPayment(
      user: user,
      rentRecordId: rentRecordId,
      amount: amount,
      method: method,
      paymentDate: paymentDate,
      isAdvancePayment: isAdvancePayment,
      referenceNumber: referenceNumber,
      notes: notes,
    );

    return result.when(
      success: (updated) {
        _syncAll(tenantId: updated.tenantId);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  void _syncAll({String? tenantId}) {
    _ref.invalidate(rentRecordsProvider);
    _ref.invalidate(paymentTransactionsProvider);
    if (tenantId != null) {
      _ref.invalidate(tenantPaymentsProvider(tenantId));
      _ref.invalidate(tenantHistoryProvider(tenantId));
    }
    _ref.invalidate(dashboardSummaryProvider);
  }
}
