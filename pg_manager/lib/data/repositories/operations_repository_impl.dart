import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/operations_local_datasource.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_notice.dart';
import 'package:pg_manager/domain/entities/pg_visitor.dart';
import 'package:pg_manager/domain/repositories/operations_repository.dart';

class OperationsRepositoryImpl implements OperationsRepository {
  OperationsRepositoryImpl({
    required OperationsLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  final OperationsLocalDataSource _localDataSource;

  @override
  Future<Result<List<PgNotice>>> getNotices({
    required AppUser user,
    String? propertyId,
  }) async {
    try {
      final items = await _localDataSource.getNotices(
        user: user,
        propertyId: propertyId,
      );
      return Success<List<PgNotice>>(items);
    } on AppException catch (e) {
      return Err<List<PgNotice>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading notices', error: e, stackTrace: st);
      return const Err<List<PgNotice>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgNotice>> saveNotice({
    required AppUser user,
    required PgNotice notice,
  }) async {
    if (!user.hasPermission(AppPermission.manageNoticesAndVisitors)) {
      return const Err<PgNotice>(PermissionFailure());
    }
    try {
      final saved = await _localDataSource.saveNotice(
        user: user,
        notice: notice,
      );
      return Success<PgNotice>(saved);
    } on AppException catch (e) {
      return Err<PgNotice>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error saving notice', error: e, stackTrace: st);
      return const Err<PgNotice>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> deleteNotice({
    required AppUser user,
    required String noticeId,
  }) async {
    if (!user.hasPermission(AppPermission.manageNoticesAndVisitors)) {
      return const Err<void>(PermissionFailure());
    }
    try {
      await _localDataSource.deleteNotice(user: user, noticeId: noticeId);
      return const Success<void>(null);
    } on AppException catch (e) {
      return Err<void>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error deleting notice', error: e, stackTrace: st);
      return const Err<void>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<List<PgVisitor>>> getVisitors({
    required AppUser user,
    String? propertyId,
  }) async {
    try {
      final items = await _localDataSource.getVisitors(
        user: user,
        propertyId: propertyId,
      );
      return Success<List<PgVisitor>>(items);
    } on AppException catch (e) {
      return Err<List<PgVisitor>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading visitors', error: e, stackTrace: st);
      return const Err<List<PgVisitor>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgVisitor>> logVisitorEntry({
    required AppUser user,
    required PgVisitor visitor,
  }) async {
    if (!user.hasPermission(AppPermission.manageNoticesAndVisitors)) {
      return const Err<PgVisitor>(PermissionFailure());
    }
    try {
      final saved = await _localDataSource.logVisitorEntry(
        user: user,
        visitor: visitor,
      );
      return Success<PgVisitor>(saved);
    } on AppException catch (e) {
      return Err<PgVisitor>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error logging visitor', error: e, stackTrace: st);
      return const Err<PgVisitor>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgVisitor>> markVisitorCheckOut({
    required AppUser user,
    required String visitorId,
  }) async {
    if (!user.hasPermission(AppPermission.manageNoticesAndVisitors)) {
      return const Err<PgVisitor>(PermissionFailure());
    }
    try {
      final updated = await _localDataSource.markVisitorCheckOut(
        user: user,
        visitorId: visitorId,
      );
      return Success<PgVisitor>(updated);
    } on AppException catch (e) {
      return Err<PgVisitor>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error checking out visitor', error: e, stackTrace: st);
      return const Err<PgVisitor>(UnexpectedFailure());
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
