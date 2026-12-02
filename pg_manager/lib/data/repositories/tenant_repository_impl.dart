import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/tenant_local_datasource.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/repositories/tenant_repository.dart';

class TenantRepositoryImpl implements TenantRepository {
  TenantRepositoryImpl({
    required TenantLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  final TenantLocalDataSource _localDataSource;

  @override
  Future<Result<List<PgTenant>>> getTenants({
    required AppUser user,
    String? propertyId,
  }) async {
    try {
      final items = await _localDataSource.getTenants(
        user: user,
        propertyId: propertyId,
      );
      return Success<List<PgTenant>>(items);
    } on AppException catch (e) {
      return Err<List<PgTenant>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading tenants', error: e, stackTrace: st);
      return const Err<List<PgTenant>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<List<TenantDocumentItem>>> getTenantDocuments({
    required AppUser user,
    required String tenantId,
  }) async {
    if (!user.hasPermission(AppPermission.viewSensitiveDocuments)) {
      return const Err<List<TenantDocumentItem>>(
        PermissionFailure(
          message: 'Your role is not authorized to view tenant identity documents.',
        ),
      );
    }

    try {
      final items = await _localDataSource.getTenantDocuments(
        user: user,
        tenantId: tenantId,
      );
      return Success<List<TenantDocumentItem>>(items);
    } on AppException catch (e) {
      return Err<List<TenantDocumentItem>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading tenant documents', error: e, stackTrace: st);
      return const Err<List<TenantDocumentItem>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<List<TenantPaymentSummaryItem>>> getTenantPayments({
    required AppUser user,
    required String tenantId,
  }) async {
    try {
      final items = await _localDataSource.getTenantPayments(
        user: user,
        tenantId: tenantId,
      );
      return Success<List<TenantPaymentSummaryItem>>(items);
    } on AppException catch (e) {
      return Err<List<TenantPaymentSummaryItem>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading tenant payments', error: e, stackTrace: st);
      return const Err<List<TenantPaymentSummaryItem>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<List<TenantActivityEntry>>> getTenantHistory({
    required AppUser user,
    required String tenantId,
  }) async {
    try {
      final items = await _localDataSource.getTenantHistory(
        user: user,
        tenantId: tenantId,
      );
      return Success<List<TenantActivityEntry>>(items);
    } on AppException catch (e) {
      return Err<List<TenantActivityEntry>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading tenant history', error: e, stackTrace: st);
      return const Err<List<TenantActivityEntry>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgTenant>> saveTenant({
    required AppUser user,
    required PgTenant tenant,
    String? localPhotoPath,
    String? localIdDocumentPath,
  }) async {
    if (!user.hasPermission(AppPermission.manageTenants)) {
      return const Err<PgTenant>(
        PermissionFailure(
          message: 'You do not have permission to add or edit tenants.',
        ),
      );
    }

    try {
      final saved = await _localDataSource.saveTenant(
        user: user,
        tenant: tenant,
        localPhotoPath: localPhotoPath,
        localIdDocumentPath: localIdDocumentPath,
      );
      return Success<PgTenant>(saved);
    } on AppException catch (e) {
      return Err<PgTenant>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error saving tenant', error: e, stackTrace: st);
      return const Err<PgTenant>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<TenantDocumentItem>> addTenantDocument({
    required AppUser user,
    required String tenantId,
    required TenantDocumentCategory category,
    required String title,
    required String localFilePath,
  }) async {
    if (!user.hasPermission(AppPermission.viewSensitiveDocuments)) {
      return const Err<TenantDocumentItem>(
        PermissionFailure(
          message: 'You do not have permission to upload tenant documents.',
        ),
      );
    }

    try {
      final doc = await _localDataSource.addTenantDocument(
        user: user,
        tenantId: tenantId,
        category: category,
        title: title,
        localFilePath: localFilePath,
      );
      return Success<TenantDocumentItem>(doc);
    } on AppException catch (e) {
      return Err<TenantDocumentItem>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error uploading tenant document', error: e, stackTrace: st);
      return const Err<TenantDocumentItem>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgTenant>> updatePoliceVerification({
    required AppUser user,
    required String tenantId,
    required PoliceVerificationStatus status,
  }) async {
    if (!user.hasPermission(AppPermission.manageTenants)) {
      return const Err<PgTenant>(PermissionFailure());
    }

    try {
      final updated = await _localDataSource.updatePoliceVerification(
        user: user,
        tenantId: tenantId,
        status: status,
      );
      return Success<PgTenant>(updated);
    } on AppException catch (e) {
      return Err<PgTenant>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error updating police verification', error: e, stackTrace: st);
      return const Err<PgTenant>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgTenant>> transferTenantRoom({
    required AppUser user,
    required String tenantId,
    required String targetPropertyId,
    required String targetPropertyName,
    required String targetRoomId,
    required String targetRoomNumber,
    required String targetBedId,
    required String targetBedNumber,
    required double newMonthlyRent,
  }) async {
    if (!user.hasPermission(AppPermission.manageTenants)) {
      return const Err<PgTenant>(PermissionFailure());
    }

    try {
      final updated = await _localDataSource.transferTenantRoom(
        user: user,
        tenantId: tenantId,
        targetPropertyId: targetPropertyId,
        targetPropertyName: targetPropertyName,
        targetRoomId: targetRoomId,
        targetRoomNumber: targetRoomNumber,
        targetBedId: targetBedId,
        targetBedNumber: targetBedNumber,
        newMonthlyRent: newMonthlyRent,
      );
      return Success<PgTenant>(updated);
    } on AppException catch (e) {
      return Err<PgTenant>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error transferring tenant room', error: e, stackTrace: st);
      return const Err<PgTenant>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgTenant>> checkOutTenant({
    required AppUser user,
    required String tenantId,
    required DateTime actualLeavingDate,
    required bool depositRefunded,
    String? checkoutNotes,
  }) async {
    if (!user.hasPermission(AppPermission.manageTenants)) {
      return const Err<PgTenant>(PermissionFailure());
    }

    try {
      final updated = await _localDataSource.checkOutTenant(
        user: user,
        tenantId: tenantId,
        actualLeavingDate: actualLeavingDate,
        depositRefunded: depositRefunded,
        checkoutNotes: checkoutNotes,
      );
      return Success<PgTenant>(updated);
    } on AppException catch (e) {
      return Err<PgTenant>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error checking out tenant', error: e, stackTrace: st);
      return const Err<PgTenant>(UnexpectedFailure());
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
