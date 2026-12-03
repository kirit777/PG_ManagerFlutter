import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/datasources/expense_local_datasource.dart';
import 'package:pg_manager/data/repositories/expense_repository_impl.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';
import 'package:pg_manager/domain/repositories/expense_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/payments/providers/rent_provider.dart';

final expenseLocalDataSourceProvider =
    Provider<ExpenseLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return ExpenseLocalDataSource(cacheService);
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  final localDataSource = ref.watch(expenseLocalDataSourceProvider);
  return ExpenseRepositoryImpl(localDataSource: localDataSource);
});

final expenseCategoryFilterProvider =
    StateProvider<ExpenseCategory?>((ref) => null);

final expenseSearchQueryProvider = StateProvider<String>((ref) => '');

final expensesProvider = FutureProvider<List<PgExpense>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PgExpense>[];

  final propertyId = ref.watch(selectedPropertyIdProvider);
  final monthKey = ref.watch(selectedBillingMonthProvider);
  final repository = ref.watch(expenseRepositoryProvider);

  final result = await repository.getExpenses(
    user: user,
    propertyId: propertyId,
    monthKey: monthKey,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final filteredExpensesProvider =
    Provider<AsyncValue<List<PgExpense>>>((ref) {
  final expensesAsync = ref.watch(expensesProvider);
  final categoryFilter = ref.watch(expenseCategoryFilterProvider);
  final query = ref.watch(expenseSearchQueryProvider).trim().toLowerCase();

  return expensesAsync.whenData((items) {
    return items.where((exp) {
      if (categoryFilter != null && exp.category != categoryFilter) {
        return false;
      }
      if (query.isEmpty) return true;

      return exp.title.toLowerCase().contains(query) ||
          exp.category.label.toLowerCase().contains(query) ||
          exp.propertyName.toLowerCase().contains(query) ||
          (exp.vendorName?.toLowerCase().contains(query) ?? false);
    }).toList();
  });
});

final expenseSummaryProvider = Provider<ExpenseOverviewSummary>((ref) {
  final items = ref.watch(expensesProvider).valueOrNull ?? const [];
  if (items.isEmpty) return const ExpenseOverviewSummary.empty();

  var total = 0.0;
  final byCategory = <ExpenseCategory, double>{};

  for (final exp in items) {
    total += exp.amount;
    byCategory[exp.category] = (byCategory[exp.category] ?? 0) + exp.amount;
  }

  return ExpenseOverviewSummary(
    totalExpenses: total,
    transactionCount: items.length,
    categoryTotals: byCategory,
  );
});

final expenseByIdProvider =
    Provider.family<PgExpense?, String>((ref, expenseId) {
  final items = ref.watch(expensesProvider).valueOrNull ?? const [];
  for (final item in items) {
    if (item.id == expenseId) return item;
  }
  return null;
});

final expenseMutationControllerProvider =
    Provider<ExpenseMutationController>((ref) {
  return ExpenseMutationController(ref);
});

class ExpenseMutationController {
  ExpenseMutationController(this._ref);

  final Ref _ref;

  Future<Failure?> saveExpense(PgExpense expense) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(expenseRepositoryProvider);
    final result = await repository.saveExpense(
      user: user,
      expense: expense,
    );

    return result.when(
      success: (_) {
        _syncAll();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> deleteOrArchiveExpense({
    required String expenseId,
    required bool permanentDelete,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(expenseRepositoryProvider);
    final result = await repository.deleteOrArchiveExpense(
      user: user,
      expenseId: expenseId,
      permanentDelete: permanentDelete,
    );

    return result.when(
      success: (_) {
        _syncAll();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  void _syncAll() {
    _ref.invalidate(expensesProvider);
    _ref.invalidate(dashboardSummaryProvider);
  }
}
