import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';

abstract interface class RentRepository {
  Future<Result<List<RentRecord>>> getRentRecords({
    required AppUser user,
    String? propertyId,
    String? billingMonth,
  });

  Future<Result<List<PaymentTransaction>>> getPaymentTransactions({
    required AppUser user,
    String? propertyId,
    String? tenantId,
  });

  Future<Result<int>> generateMonthlyRent({
    required AppUser user,
    required String billingMonth,
    String? propertyId,
  });

  Future<Result<RentRecord>> applyAdjustments({
    required AppUser user,
    required String rentRecordId,
    required double discountAmount,
    required double lateFeeAmount,
    String? notes,
  });

  Future<Result<RentRecord>> collectPayment({
    required AppUser user,
    required String rentRecordId,
    required double amount,
    required PaymentMethod method,
    required DateTime paymentDate,
    bool isAdvancePayment = false,
    String? referenceNumber,
    String? notes,
  });
}
