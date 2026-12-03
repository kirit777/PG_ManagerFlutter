import 'package:equatable/equatable.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';

enum EmployeeRole {
  watchman('watchman', 'Watchman'),
  cleaner('cleaner', 'Cleaner'),
  cook('cook', 'Cook'),
  manager('manager', 'Manager'),
  maintenance('maintenance', 'Maintenance'),
  receptionist('receptionist', 'Receptionist'),
  other('other', 'Other');

  const EmployeeRole(this.value, this.label);

  final String value;
  final String label;

  static EmployeeRole fromValue(String? raw) {
    return EmployeeRole.values.firstWhere(
      (r) => r.value == raw?.toLowerCase().trim(),
      orElse: () => EmployeeRole.other,
    );
  }
}

enum AttendanceStatus {
  present('present', 'Present'),
  absent('absent', 'Absent'),
  halfDay('half_day', 'Half Day'),
  onLeave('on_leave', 'On Leave');

  const AttendanceStatus(this.value, this.label);

  final String value;
  final String label;

  static AttendanceStatus fromValue(String? raw) {
    return AttendanceStatus.values.firstWhere(
      (s) => s.value == raw?.toLowerCase().trim(),
      orElse: () => AttendanceStatus.present,
    );
  }
}

class AttendanceEntry extends Equatable {
  const AttendanceEntry({
    required this.id,
    required this.businessId,
    required this.employeeId,
    required this.dateKey,
    required this.date,
    required this.status,
    required this.markedBy,
    required this.updatedAt,
    this.notes,
  });

  final String id;
  final String businessId;
  final String employeeId;
  final String dateKey;
  final DateTime date;
  final AttendanceStatus status;
  final String? notes;
  final String markedBy;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
        id,
        businessId,
        employeeId,
        dateKey,
        date,
        status,
        notes,
        markedBy,
        updatedAt,
      ];
}

class SalaryRecord extends Equatable {
  const SalaryRecord({
    required this.id,
    required this.businessId,
    required this.employeeId,
    required this.employeeName,
    required this.employeeRole,
    required this.propertyId,
    required this.propertyName,
    required this.salaryMonth,
    required this.baseSalary,
    required this.advancePaid,
    required this.deductions,
    required this.paidAmount,
    required this.isPaid,
    required this.createdAt,
    required this.updatedAt,
    this.paymentMethod,
    this.paidDate,
    this.notes,
  });

  final String id;
  final String businessId;
  final String employeeId;
  final String employeeName;
  final EmployeeRole employeeRole;
  final String propertyId;
  final String propertyName;
  final String salaryMonth;
  final double baseSalary;
  final double advancePaid;
  final double deductions;
  final double paidAmount;
  final bool isPaid;
  final PaymentMethod? paymentMethod;
  final DateTime? paidDate;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get netPayable =>
      (baseSalary - advancePaid - deductions).clamp(0.0, double.infinity);

  double get balanceDue =>
      isPaid ? 0.0 : (netPayable - paidAmount).clamp(0.0, double.infinity);

  SalaryRecord copyWith({
    String? id,
    String? businessId,
    String? employeeId,
    String? employeeName,
    EmployeeRole? employeeRole,
    String? propertyId,
    String? propertyName,
    String? salaryMonth,
    double? baseSalary,
    double? advancePaid,
    double? deductions,
    double? paidAmount,
    bool? isPaid,
    PaymentMethod? paymentMethod,
    DateTime? paidDate,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SalaryRecord(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      employeeId: employeeId ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      employeeRole: employeeRole ?? this.employeeRole,
      propertyId: propertyId ?? this.propertyId,
      propertyName: propertyName ?? this.propertyName,
      salaryMonth: salaryMonth ?? this.salaryMonth,
      baseSalary: baseSalary ?? this.baseSalary,
      advancePaid: advancePaid ?? this.advancePaid,
      deductions: deductions ?? this.deductions,
      paidAmount: paidAmount ?? this.paidAmount,
      isPaid: isPaid ?? this.isPaid,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paidDate: paidDate ?? this.paidDate,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        businessId,
        employeeId,
        employeeName,
        employeeRole,
        propertyId,
        propertyName,
        salaryMonth,
        baseSalary,
        advancePaid,
        deductions,
        paidAmount,
        isPaid,
        paymentMethod,
        paidDate,
        notes,
        createdAt,
        updatedAt,
      ];
}

class PgEmployee extends Equatable {
  const PgEmployee({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.propertyName,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.shiftTiming,
    required this.joiningDate,
    required this.monthlySalary,
    required this.createdAt,
    required this.updatedAt,
    this.email,
    this.photoPath,
    this.address,
    this.identityDocType = IdentityDocType.aadhaar,
    this.identityDocNumber = '',
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.isActive = true,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String propertyName;
  final String fullName;
  final String phone;
  final String? email;
  final String? photoPath;
  final String? address;
  final EmployeeRole role;
  final String shiftTiming;
  final DateTime joiningDate;
  final double monthlySalary;
  final IdentityDocType identityDocType;
  final String identityDocNumber;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get maskedIdNumber {
    final clean = identityDocNumber.replaceAll(RegExp(r'\s+'), '');
    if (clean.isEmpty) return 'Not Provided';
    if (clean.length <= 4) return 'XXXX';
    return 'XXXX-XXXX-${clean.substring(clean.length - 4)}';
  }

  PgEmployee copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    String? propertyName,
    String? fullName,
    String? phone,
    String? email,
    String? photoPath,
    String? address,
    EmployeeRole? role,
    String? shiftTiming,
    DateTime? joiningDate,
    double? monthlySalary,
    IdentityDocType? identityDocType,
    String? identityDocNumber,
    String? emergencyContactName,
    String? emergencyContactPhone,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgEmployee(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: propertyId ?? this.propertyId,
      propertyName: propertyName ?? this.propertyName,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      photoPath: photoPath ?? this.photoPath,
      address: address ?? this.address,
      role: role ?? this.role,
      shiftTiming: shiftTiming ?? this.shiftTiming,
      joiningDate: joiningDate ?? this.joiningDate,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      identityDocType: identityDocType ?? this.identityDocType,
      identityDocNumber: identityDocNumber ?? this.identityDocNumber,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        businessId,
        propertyId,
        propertyName,
        fullName,
        phone,
        email,
        photoPath,
        address,
        role,
        shiftTiming,
        joiningDate,
        monthlySalary,
        identityDocType,
        identityDocNumber,
        emergencyContactName,
        emergencyContactPhone,
        isActive,
        createdAt,
        updatedAt,
      ];
}
