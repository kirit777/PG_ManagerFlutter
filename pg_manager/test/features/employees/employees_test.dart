import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/theme/app_theme.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/employee_local_datasource.dart';
import 'package:pg_manager/data/repositories/employee_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/domain/repositories/employee_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/employees/providers/employee_provider.dart';
import 'package:pg_manager/features/employees/screens/employees_list_screen.dart';
import 'package:pg_manager/features/employees/services/salary_slip_pdf_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_emp_test_');
    cacheService = HiveCacheService();
    await cacheService.initialize(testPath: tempDir.path);
  });

  tearDown(() async {
    await cacheService.clearAllCaches();
  });

  tearDownAll(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('EmployeeRepositoryImpl & SalarySlipPdfService', () {
    test('saves employee, marks attendance, pays net salary, and builds PDF slip',
        () async {
      final now = DateTime.now();
      final owner = AppUser(
        uid: 'usr_owner',
        businessId: 'biz_1',
        fullName: 'Rahul Sharma',
        phone: '+919876543210',
        businessName: 'Green Valley Group',
        role: UserRole.owner,
        isPhoneVerified: true,
        createdAt: now,
        updatedAt: now,
      );

      final repository = EmployeeRepositoryImpl(
        localDataSource: EmployeeLocalDataSource(cacheService),
      );

      // 1. Add Employee
      final saveRes = await repository.saveEmployee(
        user: owner,
        employee: PgEmployee(
          id: '',
          businessId: 'biz_1',
          propertyId: 'prop_1',
          propertyName: 'Green Valley PG',
          fullName: 'Ramesh Kumar',
          phone: '9876543210',
          role: EmployeeRole.watchman,
          shiftTiming: 'Night Shift',
          joiningDate: now,
          monthlySalary: 15000,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(saveRes.isSuccess, isTrue);
      final emp = saveRes.valueOrNull!;

      // 2. Mark Attendance
      final attRes = await repository.markAttendance(
        user: owner,
        employeeId: emp.id,
        date: now,
        status: AttendanceStatus.present,
      );
      expect(attRes.valueOrNull?.status, AttendanceStatus.present);

      // 3. Pay Salary with 2000 advance & 500 deduction -> Net = 12500
      final payRes = await repository.paySalary(
        user: owner,
        employee: emp,
        salaryMonth: '2026-12',
        advancePaid: 2000,
        deductions: 500,
        method: PaymentMethod.bankTransfer,
        paidDate: now,
      );
      final slip = payRes.valueOrNull!;
      expect(slip.isPaid, isTrue);
      expect(slip.paidAmount, 12500);

      // 4. Generate PDF Salary Slip
      final pdfBytes = await SalarySlipPdfService.buildSalarySlipBytes(
        businessName: owner.businessName,
        record: slip,
      );
      expect(pdfBytes.isNotEmpty, isTrue);
    });
  });

  group('Phase 10 EmployeesListScreen UI', () {
    testWidgets('renders Employees directory, role filters, and payroll',
        (tester) async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final owner = AppUser(
        uid: 'usr_1',
        businessId: 'biz_1',
        fullName: 'Rahul Sharma',
        phone: '+919876543210',
        businessName: 'Green Valley Group',
        role: UserRole.owner,
        isPhoneVerified: true,
        createdAt: now,
        updatedAt: now,
      );

      final prop = PgProperty(
        id: 'prop_1',
        businessId: 'biz_1',
        name: 'Green Valley PG',
        address: 'Whitefield',
        city: 'Bengaluru',
        state: 'Karnataka',
        postalCode: '560066',
        contactNumber: '+919876543210',
        totalFloors: 3,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localStorageServiceProvider.overrideWithValue(
              LocalStorageService(prefs),
            ),
            currentUserProvider.overrideWithValue(owner),
            accessiblePropertiesProvider.overrideWith(
              (ref) async => <PgProperty>[prop],
            ),
            employeeRepositoryProvider.overrideWithValue(
              _FakeEmployeeRepository(now),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const EmployeesListScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Employees'), findsOneWidget);
      expect(find.text('Ramesh Kumar'), findsOneWidget);
      expect(find.text('Sunita Devi'), findsOneWidget);
      expect(find.text('+ Add Employee'), findsOneWidget);

      // Filter by Cleaner
      await tester.tap(find.text('Cleaner'));
      await tester.pumpAndSettle();
      expect(find.text('Sunita Devi'), findsOneWidget);
      expect(find.text('Ramesh Kumar'), findsNothing);
    });
  });
}

class _FakeEmployeeRepository implements EmployeeRepository {
  _FakeEmployeeRepository(this._now);

  final DateTime _now;

  @override
  Future<Result<List<AttendanceEntry>>> getAttendance({
    required AppUser user,
    required String employeeId,
    String? monthKey,
  }) async =>
      const Success<List<AttendanceEntry>>(<AttendanceEntry>[]);

  @override
  Future<Result<List<PgEmployee>>> getEmployees({
    required AppUser user,
    String? propertyId,
  }) async {
    return Success<List<PgEmployee>>([
      PgEmployee(
        id: 'e1',
        businessId: user.businessId,
        propertyId: 'prop_1',
        propertyName: 'Green Valley PG',
        fullName: 'Ramesh Kumar',
        phone: '9876543210',
        role: EmployeeRole.watchman,
        shiftTiming: 'Night Shift',
        joiningDate: _now,
        monthlySalary: 14000,
        createdAt: _now,
        updatedAt: _now,
      ),
      PgEmployee(
        id: 'e2',
        businessId: user.businessId,
        propertyId: 'prop_1',
        propertyName: 'Green Valley PG',
        fullName: 'Sunita Devi',
        phone: '9876511111',
        role: EmployeeRole.cleaner,
        shiftTiming: 'Day Shift',
        joiningDate: _now,
        monthlySalary: 11000,
        createdAt: _now,
        updatedAt: _now,
      ),
    ]);
  }

  @override
  Future<Result<List<SalaryRecord>>> getSalaryRecords({
    required AppUser user,
    required String employeeId,
  }) async =>
      const Success<List<SalaryRecord>>(<SalaryRecord>[]);

  @override
  Future<Result<AttendanceEntry>> markAttendance({
    required AppUser user,
    required String employeeId,
    required DateTime date,
    required AttendanceStatus status,
    String? notes,
  }) =>
      throw UnimplementedError();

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
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<PgEmployee>> saveEmployee({
    required AppUser user,
    required PgEmployee employee,
  }) async =>
      Success<PgEmployee>(employee);

  @override
  Future<Result<SalaryRecord>> saveSalaryAdjustment({
    required AppUser user,
    required PgEmployee employee,
    required String salaryMonth,
    required double advancePaid,
    required double deductions,
    String? notes,
  }) =>
      throw UnimplementedError();
}
