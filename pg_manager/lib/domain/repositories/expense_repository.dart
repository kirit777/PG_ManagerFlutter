import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';

abstract interface class ExpenseRepository {
  Future<Result<List<PgExpense>>> getExpenses({
    required AppUser user,
    String? propertyId,
    String? monthKey,
  });

  Future<Result<PgExpense>> saveExpense({
    required AppUser user,
    required PgExpense expense,
  });

  Future<Result<void>> deleteOrArchiveExpense({
    required AppUser user,
    required String expenseId,
    required bool permanentDelete,
  });
}
