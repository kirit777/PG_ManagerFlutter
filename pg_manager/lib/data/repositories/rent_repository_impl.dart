import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/rent_local_datasource.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/domain/repositories/rent_repository.dart';

class RentRepositoryImpl implements RentRepository {
  RentRepositoryImpl({
    required RentLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  final RentLocalDataSource _localDataSource;

  @override
  Future<Result<List<RentRecord>>> getRentRecords({
    required AppUser user,
    String? propertyId,
    String? billingMonth,
  }) async {
    try {
      final items = await _localDataSource.getRentRecords(
        user: user,
        propertyId: propertyId,
        billingMonth: billingMonth,
      );
      return Success<List<RentRecord>>(items);
    } on AppException catch (e) {
      return Err<List<RentRecord>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading rent records', error: e, stackTrace: st);
      return const Err<List<RentRecord>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<List<PaymentTransaction>>> getPaymentTransactions({
    required AppUser user,
    String? propertyId,
    String? tenantId,
  }) async {
    try {
      final items = await _localDataSource.getPaymentTransactions(
        user: user,
        propertyId: propertyId,
        tenantId: tenantId,
      );
      return Success<List<PaymentTransaction>>(items);
    } on AppException catch (e) {
      return Err<List<PaymentTransaction>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading payments', error: e, stackTrace: st);
      return const Err<List<PaymentTransaction>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<int>> generateMonthlyRent({
    required AppUser user,
    required String billingMonth,
    String? propertyId,
  }) async {
    if (!user.hasPermission(AppPermission.collectRentAndPayments)) {
      return const Err<int>(PermissionFailure());
    }

    try {
      final count = await _localDataSource.generateMonthlyRent(
        user: user,
        billingMonth: billingMonth,
        propertyId: propertyId,
      );
      return Success<int>(count);
    } on AppException catch (e) {
      return Err<int>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error generating monthly rent', error: e, stackTrace: st);
      return const Err<int>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<RentRecord>> applyAdjustments({
    required AppUser user,
    required String rentRecordId,
    required double discountAmount,
    required double lateFeeAmount,
    String? notes,
  }) async {
    if (!user.hasPermission(AppPermission.collectRentAndPayments)) {
      return const Err<RentRecord>(PermissionFailure());
    }

    try {
      final updated = await _localDataSource.applyAdjustments(
        user: user,
        rentRecordId: rentRecordId,
        discountAmount: discountAmount,
        lateFeeAmount: lateFeeAmount,
        notes: notes,
      );
      return Success<RentRecord>(updated);
    } on AppException catch (e) {
      return Err<RentRecord>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error applying rent adjustments', error: e, stackTrace: st);
      return const Err<RentRecord>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<RentRecord>> collectPayment({
    required AppUser user,
    required String rentRecordId,
    required double amount,
    required PaymentMethod method,
    required DateTime paymentDate,
    bool isAdvancePayment = false,
    String? referenceNumber,
    String? notes,
  }) async {
    if (!user.hasPermission(AppPermission.collectRentAndPayments)) {
      return const Err<RentRecord>(PermissionFailure());
    }

    try {
      final updated = await _localDataSource.collectPayment(
        user: user,
        rentRecordId: rentRecordId,
        amount: amount,
        method: method,
        paymentDate: paymentDate,
        isAdvancePayment: isAdvancePayment,
        referenceNumber: referenceNumber,
        notes: notes,
      );
      return Success<RentRecord>(updated);
    } on AppException catch (e) {
      return Err<RentRecord>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error collecting payment', error: e, stackTrace: st);
      return const Err<RentRecord>(UnexpectedFailure());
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
