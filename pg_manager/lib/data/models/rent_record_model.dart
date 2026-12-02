import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';

class RentRecordModel extends RentRecord {
  const RentRecordModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.propertyName,
    required super.tenantId,
    required super.tenantName,
    required super.tenantPhone,
    required super.roomNumber,
    required super.bedNumber,
    required super.billingMonth,
    required super.baseRent,
    required super.paidAmount,
    required super.dueAmount,
    required super.dueDate,
    required super.status,
    required super.createdAt,
    required super.updatedAt,
    super.discountAmount,
    super.lateFeeAmount,
    super.advanceAdjusted,
    super.paymentMethod,
    super.notes,
  });

  factory RentRecordModel.fromEntity(RentRecord entity) {
    return RentRecordModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      propertyName: entity.propertyName,
      tenantId: entity.tenantId,
      tenantName: entity.tenantName,
      tenantPhone: entity.tenantPhone,
      roomNumber: entity.roomNumber,
      bedNumber: entity.bedNumber,
      billingMonth: entity.billingMonth,
      baseRent: entity.baseRent,
      discountAmount: entity.discountAmount,
      lateFeeAmount: entity.lateFeeAmount,
      advanceAdjusted: entity.advanceAdjusted,
      paidAmount: entity.paidAmount,
      dueAmount: entity.dueAmount,
      dueDate: entity.dueDate,
      status: entity.status,
      paymentMethod: entity.paymentMethod,
      notes: entity.notes,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory RentRecordModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawMethod = map['paymentMethod']?.toString();
    return RentRecordModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      propertyName: (map['propertyName'] ?? '').toString(),
      tenantId: (map['tenantId'] ?? '').toString(),
      tenantName: (map['tenantName'] ?? '').toString(),
      tenantPhone: (map['tenantPhone'] ?? '').toString(),
      roomNumber: (map['roomNumber'] ?? '').toString(),
      bedNumber: (map['bedNumber'] ?? '').toString(),
      billingMonth: (map['billingMonth'] ?? '').toString(),
      baseRent: _parseDouble(map['baseRent']),
      discountAmount: _parseDouble(map['discountAmount']),
      lateFeeAmount: _parseDouble(map['lateFeeAmount']),
      advanceAdjusted: _parseDouble(map['advanceAdjusted']),
      paidAmount: _parseDouble(map['paidAmount']),
      dueAmount: _parseDouble(map['dueAmount']),
      dueDate: _parseDate(map['dueDate']),
      status: RentStatus.fromValue(map['status']?.toString()),
      paymentMethod: (rawMethod == null || rawMethod.isEmpty)
          ? null
          : PaymentMethod.fromValue(rawMethod),
      notes: map['notes']?.toString(),
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'propertyName': propertyName,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'tenantPhone': tenantPhone,
      'roomNumber': roomNumber,
      'bedNumber': bedNumber,
      'billingMonth': billingMonth,
      'baseRent': baseRent,
      'discountAmount': discountAmount,
      'lateFeeAmount': lateFeeAmount,
      'advanceAdjusted': advanceAdjusted,
      'paidAmount': paidAmount,
      'dueAmount': dueAmount,
      'dueDate': dueDate.toIso8601String(),
      'status': status.value,
      'paymentMethod': paymentMethod?.value,
      'notes': notes,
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

class PaymentTransactionModel extends PaymentTransaction {
  const PaymentTransactionModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.propertyName,
    required super.rentRecordId,
    required super.tenantId,
    required super.tenantName,
    required super.roomNumber,
    required super.bedNumber,
    required super.billingMonth,
    required super.amount,
    required super.method,
    required super.paymentDate,
    required super.recordedBy,
    required super.createdAt,
    super.isAdvancePayment,
    super.referenceNumber,
    super.notes,
  });

  factory PaymentTransactionModel.fromMap(Map<String, dynamic> map) {
    return PaymentTransactionModel(
      id: (map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      propertyName: (map['propertyName'] ?? '').toString(),
      rentRecordId: (map['rentRecordId'] ?? '').toString(),
      tenantId: (map['tenantId'] ?? '').toString(),
      tenantName: (map['tenantName'] ?? '').toString(),
      roomNumber: (map['roomNumber'] ?? '').toString(),
      bedNumber: (map['bedNumber'] ?? '').toString(),
      billingMonth: (map['billingMonth'] ?? '').toString(),
      amount: RentRecordModel._parseDouble(map['amount']),
      method: PaymentMethod.fromValue(map['method']?.toString()),
      isAdvancePayment: map['isAdvancePayment'] == true,
      paymentDate: RentRecordModel._parseDate(map['paymentDate']),
      referenceNumber: map['referenceNumber']?.toString(),
      notes: map['notes']?.toString(),
      recordedBy: (map['recordedBy'] ?? '').toString(),
      createdAt: RentRecordModel._parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'propertyName': propertyName,
      'rentRecordId': rentRecordId,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'roomNumber': roomNumber,
      'bedNumber': bedNumber,
      'billingMonth': billingMonth,
      'amount': amount,
      'method': method.value,
      'isAdvancePayment': isAdvancePayment,
      'paymentDate': paymentDate.toIso8601String(),
      'referenceNumber': referenceNumber,
      'notes': notes,
      'recordedBy': recordedBy,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
