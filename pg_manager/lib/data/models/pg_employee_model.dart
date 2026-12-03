import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';

typedef JsonMap = Map<String, dynamic>;

class PgEmployeeModel extends PgEmployee {
  const PgEmployeeModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.propertyName,
    required super.fullName,
    required super.phone,
    required super.role,
    required super.shiftTiming,
    required super.joiningDate,
    required super.monthlySalary,
    required super.createdAt,
    required super.updatedAt,
    super.email,
    super.photoPath,
    super.address,
    super.identityDocType,
    super.identityDocNumber,
    super.emergencyContactName,
    super.emergencyContactPhone,
    super.isActive,
  });

  factory PgEmployeeModel.fromEntity(PgEmployee entity) {
    return PgEmployeeModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      propertyName: entity.propertyName,
      fullName: entity.fullName,
      phone: entity.phone,
      email: entity.email,
      photoPath: entity.photoPath,
      address: entity.address,
      role: entity.role,
      shiftTiming: entity.shiftTiming,
      joiningDate: entity.joiningDate,
      monthlySalary: entity.monthlySalary,
      identityDocType: entity.identityDocType,
      identityDocNumber: entity.identityDocNumber,
      emergencyContactName: entity.emergencyContactName,
      emergencyContactPhone: entity.emergencyContactPhone,
      isActive: entity.isActive,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory PgEmployeeModel.fromMap(JsonMap map, {String? docId}) {
    return PgEmployeeModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      propertyName: (map['propertyName'] ?? '').toString(),
      fullName: (map['fullName'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      email: map['email']?.toString(),
      photoPath: map['photoPath']?.toString(),
      address: map['address']?.toString(),
      role: EmployeeRole.fromValue(map['role']?.toString()),
      shiftTiming: (map['shiftTiming'] ?? 'Day Shift').toString(),
      joiningDate: _parseDate(map['joiningDate']),
      monthlySalary: _parseDouble(map['monthlySalary']),
      identityDocType:
          IdentityDocType.fromValue(map['identityDocType']?.toString()),
      identityDocNumber: (map['identityDocNumber'] ?? '').toString(),
      emergencyContactName: map['emergencyContactName']?.toString(),
      emergencyContactPhone: map['emergencyContactPhone']?.toString(),
      isActive: map['isActive'] != false,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  JsonMap toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'propertyName': propertyName,
      'fullName': fullName,
      'phone': phone,
      'email': email,
      'photoPath': photoPath,
      'address': address,
      'role': role.value,
      'shiftTiming': shiftTiming,
      'joiningDate': joiningDate.toIso8601String(),
      'monthlySalary': monthlySalary,
      'identityDocType': identityDocType.value,
      'identityDocNumber': identityDocNumber,
      'emergencyContactName': emergencyContactName,
      'emergencyContactPhone': emergencyContactPhone,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  static double _parseDouble(dynamic raw) {
    if (raw is double) return raw;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? 0.0;
  }

  static DateTime _parseDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    return DateTime.now();
  }
}

class AttendanceEntryModel extends AttendanceEntry {
  const AttendanceEntryModel({
    required super.id,
    required super.businessId,
    required super.employeeId,
    required super.dateKey,
    required super.date,
    required super.status,
    required super.markedBy,
    required super.updatedAt,
    super.notes,
  });

  factory AttendanceEntryModel.fromMap(JsonMap map) {
    return AttendanceEntryModel(
      id: (map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      employeeId: (map['employeeId'] ?? '').toString(),
      dateKey: (map['dateKey'] ?? '').toString(),
      date: PgEmployeeModel._parseDate(map['date']),
      status: AttendanceStatus.fromValue(map['status']?.toString()),
      notes: map['notes']?.toString(),
      markedBy: (map['markedBy'] ?? '').toString(),
      updatedAt: PgEmployeeModel._parseDate(map['updatedAt']),
    );
  }

  JsonMap toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'employeeId': employeeId,
      'dateKey': dateKey,
      'date': date.toIso8601String(),
      'status': status.value,
      'notes': notes,
      'markedBy': markedBy,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class SalaryRecordModel extends SalaryRecord {
  const SalaryRecordModel({
    required super.id,
    required super.businessId,
    required super.employeeId,
    required super.employeeName,
    required super.employeeRole,
    required super.propertyId,
    required super.propertyName,
    required super.salaryMonth,
    required super.baseSalary,
    required super.advancePaid,
    required super.deductions,
    required super.paidAmount,
    required super.isPaid,
    required super.createdAt,
    required super.updatedAt,
    super.paymentMethod,
    super.paidDate,
    super.notes,
  });

  factory SalaryRecordModel.fromMap(JsonMap map) {
    final rawMethod = map['paymentMethod']?.toString();
    final rawPaidDate = map['paidDate']?.toString();
    return SalaryRecordModel(
      id: (map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      employeeId: (map['employeeId'] ?? '').toString(),
      employeeName: (map['employeeName'] ?? '').toString(),
      employeeRole: EmployeeRole.fromValue(map['employeeRole']?.toString()),
      propertyId: (map['propertyId'] ?? '').toString(),
      propertyName: (map['propertyName'] ?? '').toString(),
      salaryMonth: (map['salaryMonth'] ?? '').toString(),
      baseSalary: PgEmployeeModel._parseDouble(map['baseSalary']),
      advancePaid: PgEmployeeModel._parseDouble(map['advancePaid']),
      deductions: PgEmployeeModel._parseDouble(map['deductions']),
      paidAmount: PgEmployeeModel._parseDouble(map['paidAmount']),
      isPaid: map['isPaid'] == true,
      paymentMethod: (rawMethod == null || rawMethod.isEmpty)
          ? null
          : PaymentMethod.fromValue(rawMethod),
      paidDate: (rawPaidDate == null || rawPaidDate.isEmpty)
          ? null
          : DateTime.tryParse(rawPaidDate),
      notes: map['notes']?.toString(),
      createdAt: PgEmployeeModel._parseDate(map['createdAt']),
      updatedAt: PgEmployeeModel._parseDate(map['updatedAt']),
    );
  }

  JsonMap toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'employeeRole': employeeRole.value,
      'propertyId': propertyId,
      'propertyName': propertyName,
      'salaryMonth': salaryMonth,
      'baseSalary': baseSalary,
      'advancePaid': advancePaid,
      'deductions': deductions,
      'paidAmount': paidAmount,
      'isPaid': isPaid,
      'paymentMethod': paymentMethod?.value,
      'paidDate': paidDate?.toIso8601String(),
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
