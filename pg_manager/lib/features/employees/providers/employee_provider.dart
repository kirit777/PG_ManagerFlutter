import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/datasources/employee_local_datasource.dart';
import 'package:pg_manager/data/repositories/employee_repository_impl.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/domain/repositories/employee_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';

final employeeLocalDataSourceProvider =
    Provider<EmployeeLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return EmployeeLocalDataSource(cacheService);
});

final employeeRepositoryProvider = Provider<EmployeeRepository>((ref) {
  final localDataSource = ref.watch(employeeLocalDataSourceProvider);
  return EmployeeRepositoryImpl(localDataSource: localDataSource);
});

final employeeRoleFilterProvider = StateProvider<EmployeeRole?>((ref) => null);

final employeeSearchQueryProvider = StateProvider<String>((ref) => '');

final employeesProvider = FutureProvider<List<PgEmployee>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PgEmployee>[];

  final propertyId = ref.watch(selectedPropertyIdProvider);
  final repository = ref.watch(employeeRepositoryProvider);

  final result = await repository.getEmployees(
    user: user,
    propertyId: propertyId,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final filteredEmployeesProvider =
    Provider<AsyncValue<List<PgEmployee>>>((ref) {
  final employeesAsync = ref.watch(employeesProvider);
  final roleFilter = ref.watch(employeeRoleFilterProvider);
  final query = ref.watch(employeeSearchQueryProvider).trim().toLowerCase();

  return employeesAsync.whenData((items) {
    return items.where((emp) {
      if (roleFilter != null && emp.role != roleFilter) return false;
      if (query.isEmpty) return true;

      return emp.fullName.toLowerCase().contains(query) ||
          emp.phone.toLowerCase().contains(query) ||
          emp.role.label.toLowerCase().contains(query) ||
          emp.propertyName.toLowerCase().contains(query);
    }).toList();
  });
});

final employeeByIdProvider =
    Provider.family<PgEmployee?, String>((ref, employeeId) {
  final items = ref.watch(employeesProvider).valueOrNull ?? const [];
  for (final item in items) {
    if (item.id == employeeId) return item;
  }
  return null;
});

final employeeAttendanceProvider =
    FutureProvider.family<List<AttendanceEntry>, String>(
        (ref, employeeId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <AttendanceEntry>[];

  final repository = ref.watch(employeeRepositoryProvider);
  final result = await repository.getAttendance(
    user: user,
    employeeId: employeeId,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final employeeSalaryRecordsProvider =
    FutureProvider.family<List<SalaryRecord>, String>((ref, employeeId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <SalaryRecord>[];

  final repository = ref.watch(employeeRepositoryProvider);
  final result = await repository.getSalaryRecords(
    user: user,
    employeeId: employeeId,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final employeeMutationControllerProvider =
    Provider<EmployeeMutationController>((ref) {
  return EmployeeMutationController(ref);
});

class EmployeeMutationController {
  EmployeeMutationController(this._ref);

  final Ref _ref;

  Future<Failure?> saveEmployee(PgEmployee employee) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(employeeRepositoryProvider);
    final result = await repository.saveEmployee(
      user: user,
      employee: employee,
    );

    return result.when(
      success: (_) {
        _ref.invalidate(employeesProvider);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> markAttendance({
    required String employeeId,
    required DateTime date,
    required AttendanceStatus status,
    String? notes,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(employeeRepositoryProvider);
    final result = await repository.markAttendance(
      user: user,
      employeeId: employeeId,
      date: date,
      status: status,
      notes: notes,
    );

    return result.when(
      success: (_) {
        _ref.invalidate(employeeAttendanceProvider(employeeId));
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> saveSalaryAdjustment({
    required PgEmployee employee,
    required String salaryMonth,
    required double advancePaid,
    required double deductions,
    String? notes,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(employeeRepositoryProvider);
    final result = await repository.saveSalaryAdjustment(
      user: user,
      employee: employee,
      salaryMonth: salaryMonth,
      advancePaid: advancePaid,
      deductions: deductions,
      notes: notes,
    );

    return result.when(
      success: (_) {
        _ref.invalidate(employeeSalaryRecordsProvider(employee.id));
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> paySalary({
    required PgEmployee employee,
    required String salaryMonth,
    required double advancePaid,
    required double deductions,
    required PaymentMethod method,
    required DateTime paidDate,
    String? notes,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(employeeRepositoryProvider);
    final result = await repository.paySalary(
      user: user,
      employee: employee,
      salaryMonth: salaryMonth,
      advancePaid: advancePaid,
      deductions: deductions,
      method: method,
      paidDate: paidDate,
      notes: notes,
    );

    return result.when(
      success: (_) {
        _ref.invalidate(employeeSalaryRecordsProvider(employee.id));
        _ref.invalidate(dashboardSummaryProvider);
        return null;
      },
      failure: (failure) => failure,
    );
  }
}
