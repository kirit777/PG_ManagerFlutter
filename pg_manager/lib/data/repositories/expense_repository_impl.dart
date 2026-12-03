import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/expense_local_datasource.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';
import 'package:pg_manager/domain/repositories/expense_repository.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  ExpenseRepositoryImpl({
    required ExpenseLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  final ExpenseLocalDataSource _localDataSource;

  @override
  Future<Result<List<PgExpense>>> getExpenses({
    required AppUser user,
    String? propertyId,
    String? monthKey,
  }) async {
    try {
      final items = await _localDataSource.getExpenses(
        user: user,
        propertyId: propertyId,
        monthKey: monthKey,
      );
      return Success<List<PgExpense>>(items);
    } on AppException catch (e) {
      return Err<List<PgExpense>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading expenses', error: e, stackTrace: st);
      return const Err<List<PgExpense>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgExpense>> saveExpense({
    required AppUser user,
    required PgExpense expense,
  }) async {
    if (!user.hasPermission(AppPermission.manageExpenses)) {
      return const Err<PgExpense>(PermissionFailure());
    }

    try {
      final saved = await _localDataSource.saveExpense(
        user: user,
        expense: expense,
      );
      return Success<PgExpense>(saved);
    } on AppException catch (e) {
      return Err<PgExpense>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error saving expense', error: e, stackTrace: st);
      return const Err<PgExpense>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> deleteOrArchiveExpense({
    required AppUser user,
    required String expenseId,
    required bool permanentDelete,
  }) async {
    if (!user.hasPermission(AppPermission.manageExpenses) ||
        (permanentDelete && !user.hasPermission(AppPermission.deleteRecords))) {
      return const Err<void>(PermissionFailure());
    }

    try {
      await _localDataSource.deleteOrArchiveExpense(
        user: user,
        expenseId: expenseId,
        permanentDelete: permanentDelete,
      );
      return const Success<void>(null);
    } on AppException catch (e) {
      return Err<void>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error deleting expense', error: e, stackTrace: st);
      return const Err<void>(UnexpectedFailure());
    }
  }

  Failure _mapException(AppException exception) {
    return switch (exception) {
      AuthException(:final message, :final code) =>
        AuthFailure(message: message, code: code),
      NetworkException(:final message, :final code) =>
        NetworkFailure(message: message, code: code),
      DatabaseException(:final message, :final code) =>
        DatabaseFailure(message: message, code: code),
      StorageException(:final message, :final code) =>
        StorageFailure(message: message, code: code),
      PermissionDeniedException(:final message, :final code) =>
        PermissionFailure(message: message, code: code),
      ValidationException(:final message, :final code) =>
        ValidationFailure(message: message, code: code),
      CacheException(:final message, :final code) =>
        CacheFailure(message: message, code: code),
    };
  }
}
