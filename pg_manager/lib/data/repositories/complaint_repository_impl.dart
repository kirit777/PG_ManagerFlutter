import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/complaint_local_datasource.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';
import 'package:pg_manager/domain/repositories/complaint_repository.dart';

class ComplaintRepositoryImpl implements ComplaintRepository {
  ComplaintRepositoryImpl({
    required ComplaintLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  final ComplaintLocalDataSource _localDataSource;

  @override
  Future<Result<List<PgComplaint>>> getComplaints({
    required AppUser user,
    String? propertyId,
  }) async {
    try {
      final items = await _localDataSource.getComplaints(
        user: user,
        propertyId: propertyId,
      );
      return Success<List<PgComplaint>>(items);
    } on AppException catch (e) {
      return Err<List<PgComplaint>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading complaints', error: e, stackTrace: st);
      return const Err<List<PgComplaint>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgComplaint>> saveComplaint({
    required AppUser user,
    required PgComplaint complaint,
  }) async {
    if (!user.hasPermission(AppPermission.manageComplaints)) {
      return const Err<PgComplaint>(PermissionFailure());
    }

    try {
      final saved = await _localDataSource.saveComplaint(
        user: user,
        complaint: complaint,
      );
      return Success<PgComplaint>(saved);
    } on AppException catch (e) {
      return Err<PgComplaint>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error saving complaint', error: e, stackTrace: st);
      return const Err<PgComplaint>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgComplaint>> assignEmployee({
    required AppUser user,
    required String complaintId,
    String? employeeId,
    required String employeeName,
  }) async {
    if (!user.hasPermission(AppPermission.manageComplaints)) {
      return const Err<PgComplaint>(PermissionFailure());
    }

    try {
      final updated = await _localDataSource.assignEmployee(
        user: user,
        complaintId: complaintId,
        employeeId: employeeId,
        employeeName: employeeName,
      );
      return Success<PgComplaint>(updated);
    } on AppException catch (e) {
      return Err<PgComplaint>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error assigning complaint', error: e, stackTrace: st);
      return const Err<PgComplaint>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgComplaint>> updateComplaintStatus({
    required AppUser user,
    required String complaintId,
    required ComplaintStatus status,
    double? repairCost,
    String? resolutionDetails,
    String? note,
  }) async {
    if (!user.hasPermission(AppPermission.manageComplaints)) {
      return const Err<PgComplaint>(PermissionFailure());
    }

    try {
      final updated = await _localDataSource.updateComplaintStatus(
        user: user,
        complaintId: complaintId,
        status: status,
        repairCost: repairCost,
        resolutionDetails: resolutionDetails,
        note: note,
      );
      return Success<PgComplaint>(updated);
    } on AppException catch (e) {
      return Err<PgComplaint>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error updating complaint status', error: e, stackTrace: st);
      return const Err<PgComplaint>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgComplaint>> addRepairNote({
    required AppUser user,
    required String complaintId,
    required String note,
    String? attachmentPath,
  }) async {
    if (!user.hasPermission(AppPermission.manageComplaints)) {
      return const Err<PgComplaint>(PermissionFailure());
    }

    try {
      final updated = await _localDataSource.addRepairNote(
        user: user,
        complaintId: complaintId,
        note: note,
        attachmentPath: attachmentPath,
      );
      return Success<PgComplaint>(updated);
    } on AppException catch (e) {
      return Err<PgComplaint>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error adding repair note', error: e, stackTrace: st);
      return const Err<PgComplaint>(UnexpectedFailure());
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
