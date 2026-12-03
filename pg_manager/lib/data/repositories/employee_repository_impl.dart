import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/employee_local_datasource.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/domain/repositories/employee_repository.dart';

class EmployeeRepositoryImpl implements EmployeeRepository {
  EmployeeRepositoryImpl({
    required EmployeeLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  final EmployeeLocalDataSource _localDataSource;

  @override
  Future<Result<List<PgEmployee>>> getEmployees({
    required AppUser user,
    String? propertyId,
  }) async {
    try {
      final items = await _localDataSource.getEmployees(
        user: user,
        propertyId: propertyId,
      );
      return Success<List<PgEmployee>>(items);
    } on AppException catch (e) {
      return Err<List<PgEmployee>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading employees', error: e, stackTrace: st);
      return const Err<List<PgEmployee>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgEmployee>> saveEmployee({
    required AppUser user,
    required PgEmployee employee,
  }) async {
    if (!user.hasPermission(AppPermission.manageEmployeesAndSalaries)) {
      return const Err<PgEmployee>(PermissionFailure());
    }

    try {
      final saved = await _localDataSource.saveEmployee(
        user: user,
        employee: employee,
      );
      return Success<PgEmployee>(saved);
    } on AppException catch (e) {
      return Err<PgEmployee>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error saving employee', error: e, stackTrace: st);
      return const Err<PgEmployee>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<List<AttendanceEntry>>> getAttendance({
    required AppUser user,
    required String employeeId,
    String? monthKey,
  }) async {
    try {
      final items = await _localDataSource.getAttendance(
        user: user,
        employeeId: employeeId,
        monthKey: monthKey,
      );
      return Success<List<AttendanceEntry>>(items);
    } on AppException catch (e) {
      return Err<List<AttendanceEntry>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading attendance', error: e, stackTrace: st);
      return const Err<List<AttendanceEntry>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<AttendanceEntry>> markAttendance({
    required AppUser user,
    required String employeeId,
    required DateTime date,
    required AttendanceStatus status,
    String? notes,
  }) async {
    if (!user.hasPermission(AppPermission.manageEmployeesAndSalaries)) {
      return const Err<AttendanceEntry>(PermissionFailure());
    }

    try {
      final entry = await _localDataSource.markAttendance(
        user: user,
        employeeId: employeeId,
        date: date,
        status: status,
        notes: notes,
      );
      return Success<AttendanceEntry>(entry);
    } on AppException catch (e) {
      return Err<AttendanceEntry>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error marking attendance', error: e, stackTrace: st);
      return const Err<AttendanceEntry>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<List<SalaryRecord>>> getSalaryRecords({
    required AppUser user,
    required String employeeId,
  }) async {
    if (!user.hasPermission(AppPermission.manageEmployeesAndSalaries)) {
      return const Err<List<SalaryRecord>>(PermissionFailure());
    }

    try {
      final items = await _localDataSource.getSalaryRecords(
        user: user,
        employeeId: employeeId,
      );
      return Success<List<SalaryRecord>>(items);
    } on AppException catch (e) {
      return Err<List<SalaryRecord>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading salary records', error: e, stackTrace: st);
      return const Err<List<SalaryRecord>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<SalaryRecord>> saveSalaryAdjustment({
    required AppUser user,
    required PgEmployee employee,
    required String salaryMonth,
    required double advancePaid,
    required double deductions,
    String? notes,
  }) async {
    if (!user.hasPermission(AppPermission.manageEmployeesAndSalaries)) {
      return const Err<SalaryRecord>(PermissionFailure());
    }

    try {
      final record = await _localDataSource.saveSalaryAdjustment(
        user: user,
        employee: employee,
        salaryMonth: salaryMonth,
        advancePaid: advancePaid,
        deductions: deductions,
        notes: notes,
      );
      return Success<SalaryRecord>(record);
    } on AppException catch (e) {
      return Err<SalaryRecord>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error saving salary adjustment', error: e, stackTrace: st);
      return const Err<SalaryRecord>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<SalaryRecord>> paySalary({
    required AppUser user,
    required PgEmployee employee,
    required String salaryMonth,
    required double advancePaid,
    required double deductions,
    required PaymentMethod method,
    required DateTime paidDate,
    String? notes,
  }) async {
    if (!user.hasPermission(AppPermission.manageEmployeesAndSalaries)) {
      return const Err<SalaryRecord>(PermissionFailure());
    }

    try {
      final record = await _localDataSource.paySalary(
        user: user,
        employee: employee,
        salaryMonth: salaryMonth,
        advancePaid: advancePaid,
        deductions: deductions,
        method: method,
        paidDate: paidDate,
        notes: notes,
      );
      return Success<SalaryRecord>(record);
    } on AppException catch (e) {
      return Err<SalaryRecord>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error paying salary', error: e, stackTrace: st);
      return const Err<SalaryRecord>(UnexpectedFailure());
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
