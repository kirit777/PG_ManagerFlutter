import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';

abstract interface class ComplaintRepository {
  Future<Result<List<PgComplaint>>> getComplaints({
    required AppUser user,
    String? propertyId,
  });

  Future<Result<PgComplaint>> saveComplaint({
    required AppUser user,
    required PgComplaint complaint,
  });

  Future<Result<PgComplaint>> assignEmployee({
    required AppUser user,
    required String complaintId,
    String? employeeId,
    required String employeeName,
  });

  Future<Result<PgComplaint>> updateComplaintStatus({
    required AppUser user,
    required String complaintId,
    required ComplaintStatus status,
    double? repairCost,
    String? resolutionDetails,
    String? note,
  });

  Future<Result<PgComplaint>> addRepairNote({
    required AppUser user,
    required String complaintId,
    required String note,
    String? attachmentPath,
  });
}
