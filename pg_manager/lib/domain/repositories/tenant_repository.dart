import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';

abstract interface class TenantRepository {
  Future<Result<List<PgTenant>>> getTenants({
    required AppUser user,
    String? propertyId,
  });

  Future<Result<List<TenantDocumentItem>>> getTenantDocuments({
    required AppUser user,
    required String tenantId,
  });

  Future<Result<List<TenantPaymentSummaryItem>>> getTenantPayments({
    required AppUser user,
    required String tenantId,
  });

  Future<Result<List<TenantActivityEntry>>> getTenantHistory({
    required AppUser user,
    required String tenantId,
  });

  Future<Result<PgTenant>> saveTenant({
    required AppUser user,
    required PgTenant tenant,
    String? localPhotoPath,
    String? localIdDocumentPath,
  });

  Future<Result<TenantDocumentItem>> addTenantDocument({
    required AppUser user,
    required String tenantId,
    required TenantDocumentCategory category,
    required String title,
    required String localFilePath,
  });

  Future<Result<PgTenant>> updatePoliceVerification({
    required AppUser user,
    required String tenantId,
    required PoliceVerificationStatus status,
  });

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
  });

  Future<Result<PgTenant>> checkOutTenant({
    required AppUser user,
    required String tenantId,
    required DateTime actualLeavingDate,
    required bool depositRefunded,
    String? checkoutNotes,
  });
}
