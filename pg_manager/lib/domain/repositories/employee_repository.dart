import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';

abstract interface class EmployeeRepository {
  Future<Result<List<PgEmployee>>> getEmployees({
    required AppUser user,
    String? propertyId,
  });

  Future<Result<PgEmployee>> saveEmployee({
    required AppUser user,
    required PgEmployee employee,
  });

  Future<Result<List<AttendanceEntry>>> getAttendance({
    required AppUser user,
    required String employeeId,
    String? monthKey,
  });

  Future<Result<AttendanceEntry>> markAttendance({
    required AppUser user,
    required String employeeId,
    required DateTime date,
    required AttendanceStatus status,
    String? notes,
  });

  Future<Result<List<SalaryRecord>>> getSalaryRecords({
    required AppUser user,
    required String employeeId,
  });

  Future<Result<SalaryRecord>> saveSalaryAdjustment({
    required AppUser user,
    required PgEmployee employee,
    required String salaryMonth,
    required double advancePaid,
    required double deductions,
    String? notes,
  });

  Future<Result<SalaryRecord>> paySalary({
    required AppUser user,
    required PgEmployee employee,
    required String salaryMonth,
    required double advancePaid,
    required double deductions,
    required PaymentMethod method,
    required DateTime paidDate,
    String? notes,
  });
}
