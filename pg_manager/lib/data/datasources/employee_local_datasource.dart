import 'dart:convert';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_employee_model.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:uuid/uuid.dart';

class EmployeeLocalDataSource {
  EmployeeLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;
  final Uuid _uuid = const Uuid();

  static String _employeesKey(String businessId) => 'employees_$businessId';
  static String _attendanceKey(String businessId) => 'attendance_$businessId';
  static String _salariesKey(String businessId) => 'salaries_$businessId';
  static String _activitiesKey(String businessId) => 'activities_$businessId';

  Future<List<PgEmployeeModel>> getEmployees({
    required AppUser user,
    String? propertyId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    return _readMapList(box.get(_employeesKey(user.businessId)))
        .map((m) => PgEmployeeModel.fromMap(m))
        .where((e) => user.canAccessProperty(e.propertyId))
        .where((e) => propertyId == null || e.propertyId == propertyId)
        .toList()
      ..sort((a, b) {
        if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
        return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
      });
  }

  Future<PgEmployeeModel> saveEmployee({
    required AppUser user,
    required PgEmployee employee,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_employeesKey(user.businessId)))
        .map((m) => PgEmployeeModel.fromMap(m))
        .toList();

    final isNew = employee.id.trim().isEmpty;
    final now = DateTime.now();
    final empId = isNew ? 'emp_${_uuid.v4()}' : employee.id;

    final model = PgEmployeeModel(
      id: empId,
      businessId: user.businessId,
      propertyId: employee.propertyId,
      propertyName: employee.propertyName,
      fullName: employee.fullName.trim(),
      phone: employee.phone.trim(),
      email: employee.email?.trim().isEmpty == true ? null : employee.email?.trim(),
      photoPath: employee.photoPath,
      address: employee.address?.trim().isEmpty == true
          ? null
          : employee.address?.trim(),
      role: employee.role,
      shiftTiming: employee.shiftTiming.trim().isEmpty
          ? 'Day Shift'
          : employee.shiftTiming.trim(),
      joiningDate: employee.joiningDate,
      monthlySalary: employee.monthlySalary,
      identityDocType: employee.identityDocType,
      identityDocNumber: employee.identityDocNumber.trim(),
      emergencyContactName: employee.emergencyContactName?.trim().isEmpty == true
          ? null
          : employee.emergencyContactName?.trim(),
      emergencyContactPhone:
          employee.emergencyContactPhone?.trim().isEmpty == true
              ? null
              : employee.emergencyContactPhone?.trim(),
      isActive: employee.isActive,
      createdAt: isNew ? now : employee.createdAt,
      updatedAt: now,
    );

    final updated = <PgEmployeeModel>[];
    var replaced = false;
    for (final existing in list) {
      if (existing.id == empId) {
        updated.add(model);
        replaced = true;
      } else {
        updated.add(existing);
      }
    }
    if (!replaced) {
      updated.insert(0, model);
    }

    await box.put(
      _employeesKey(user.businessId),
      jsonEncode(updated.map((e) => e.toCacheMap()).toList()),
    );

    return model;
  }

  Future<List<AttendanceEntryModel>> getAttendance({
    required AppUser user,
    required String employeeId,
    String? monthKey,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    return _readMapList(box.get(_attendanceKey(user.businessId)))
        .map((m) => AttendanceEntryModel.fromMap(m))
        .where((a) => a.employeeId == employeeId)
        .where((a) => monthKey == null || a.dateKey.startsWith(monthKey))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<AttendanceEntryModel> markAttendance({
    required AppUser user,
    required String employeeId,
    required DateTime date,
    required AttendanceStatus status,
    String? notes,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_attendanceKey(user.businessId)))
        .map((m) => AttendanceEntryModel.fromMap(m))
        .toList();

    final dateKey =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final now = DateTime.now();

    final index = list.indexWhere(
      (a) => a.employeeId == employeeId && a.dateKey == dateKey,
    );

    final entry = AttendanceEntryModel(
      id: index != -1 ? list[index].id : 'att_${_uuid.v4()}',
      businessId: user.businessId,
      employeeId: employeeId,
      dateKey: dateKey,
      date: DateTime(date.year, date.month, date.day),
      status: status,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      markedBy: user.fullName,
      updatedAt: now,
    );

    if (index != -1) {
      list[index] = entry;
    } else {
      list.insert(0, entry);
    }

    await box.put(
      _attendanceKey(user.businessId),
      jsonEncode(list.map((e) => e.toCacheMap()).toList()),
    );

    return entry;
  }

  Future<List<SalaryRecordModel>> getSalaryRecords({
    required AppUser user,
    required String employeeId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    return _readMapList(box.get(_salariesKey(user.businessId)))
        .map((m) => SalaryRecordModel.fromMap(m))
        .where((s) => s.employeeId == employeeId)
        .toList()
      ..sort((a, b) => b.salaryMonth.compareTo(a.salaryMonth));
  }

  Future<SalaryRecordModel> saveSalaryAdjustment({
    required AppUser user,
    required PgEmployee employee,
    required String salaryMonth,
    required double advancePaid,
    required double deductions,
    String? notes,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_salariesKey(user.businessId)))
        .map((m) => SalaryRecordModel.fromMap(m))
        .toList();

    final index = list.indexWhere(
      (s) => s.employeeId == employee.id && s.salaryMonth == salaryMonth,
    );
    final now = DateTime.now();
    final existing = index != -1 ? list[index] : null;

    final record = SalaryRecordModel(
      id: existing?.id ?? 'sal_${_uuid.v4()}',
      businessId: user.businessId,
      employeeId: employee.id,
      employeeName: employee.fullName,
      employeeRole: employee.role,
      propertyId: employee.propertyId,
      propertyName: employee.propertyName,
      salaryMonth: salaryMonth,
      baseSalary: employee.monthlySalary,
      advancePaid: advancePaid,
      deductions: deductions,
      paidAmount: existing?.paidAmount ?? 0,
      isPaid: existing?.isPaid ?? false,
      paymentMethod: existing?.paymentMethod,
      paidDate: existing?.paidDate,
      notes: (notes == null || notes.trim().isEmpty)
          ? existing?.notes
          : notes.trim(),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    if (index != -1) {
      list[index] = record;
    } else {
      list.insert(0, record);
    }

    await box.put(
      _salariesKey(user.businessId),
      jsonEncode(list.map((e) => e.toCacheMap()).toList()),
    );

    return record;
  }

  Future<SalaryRecordModel> paySalary({
    required AppUser user,
    required PgEmployee employee,
    required String salaryMonth,
    required double advancePaid,
    required double deductions,
    required PaymentMethod method,
    required DateTime paidDate,
    String? notes,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_salariesKey(user.businessId)))
        .map((m) => SalaryRecordModel.fromMap(m))
        .toList();

    final index = list.indexWhere(
      (s) => s.employeeId == employee.id && s.salaryMonth == salaryMonth,
    );
    final now = DateTime.now();
    final existing = index != -1 ? list[index] : null;
    final netPaid = (employee.monthlySalary - advancePaid - deductions)
        .clamp(0.0, double.infinity);

    final record = SalaryRecordModel(
      id: existing?.id ?? 'sal_${_uuid.v4()}',
      businessId: user.businessId,
      employeeId: employee.id,
      employeeName: employee.fullName,
      employeeRole: employee.role,
      propertyId: employee.propertyId,
      propertyName: employee.propertyName,
      salaryMonth: salaryMonth,
      baseSalary: employee.monthlySalary,
      advancePaid: advancePaid,
      deductions: deductions,
      paidAmount: netPaid,
      isPaid: true,
      paymentMethod: method,
      paidDate: paidDate,
      notes: (notes == null || notes.trim().isEmpty)
          ? existing?.notes
          : notes.trim(),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    if (index != -1) {
      list[index] = record;
    } else {
      list.insert(0, record);
    }

    await box.put(
      _salariesKey(user.businessId),
      jsonEncode(list.map((e) => e.toCacheMap()).toList()),
    );

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: employee.propertyId,
        propertyName: employee.propertyName,
        type: ActivityType.salaryPaid,
        title: 'Salary paid to ${employee.fullName}',
        subtitle: '${employee.role.label} • $salaryMonth (${method.label})',
        amount: netPaid,
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return record;
  }

  Future<void> _appendActivity({
    required String businessId,
    required ActivityLogModel log,
  }) async {
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list =
        List<JsonMap>.from(_readMapList(box.get(_activitiesKey(businessId))))
          ..insert(0, log.toCacheMap());
    await box.put(
      _activitiesKey(businessId),
      jsonEncode(list.take(50).toList()),
    );
  }

  List<JsonMap> _readMapList(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<JsonMap>().toList();
      }
    }
    return <JsonMap>[];
  }
}
