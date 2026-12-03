import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';

typedef JsonMap = Map<String, dynamic>;

class PgExpenseModel extends PgExpense {
  const PgExpenseModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.propertyName,
    required super.category,
    required super.title,
    required super.amount,
    required super.expenseDate,
    required super.monthKey,
    required super.paymentMethod,
    required super.recordedBy,
    required super.createdAt,
    required super.updatedAt,
    super.vendorName,
    super.referenceNumber,
    super.receiptPath,
    super.notes,
    super.isArchived,
  });

  factory PgExpenseModel.fromEntity(PgExpense entity) {
    return PgExpenseModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      propertyName: entity.propertyName,
      category: entity.category,
      title: entity.title,
      amount: entity.amount,
      expenseDate: entity.expenseDate,
      monthKey: entity.monthKey,
      paymentMethod: entity.paymentMethod,
      vendorName: entity.vendorName,
      referenceNumber: entity.referenceNumber,
      receiptPath: entity.receiptPath,
      notes: entity.notes,
      recordedBy: entity.recordedBy,
      isArchived: entity.isArchived,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory PgExpenseModel.fromMap(JsonMap map, {String? docId}) {
    final expenseDate = _parseDate(map['expenseDate']);
    final rawMonthKey = map['monthKey']?.toString() ?? '';
    return PgExpenseModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      propertyName: (map['propertyName'] ?? '').toString(),
      category: ExpenseCategory.fromValue(map['category']?.toString()),
      title: (map['title'] ?? '').toString(),
      amount: _parseDouble(map['amount']),
      expenseDate: expenseDate,
      monthKey: rawMonthKey.isNotEmpty
          ? rawMonthKey
          : PgExpense.monthKeyFromDate(expenseDate),
      paymentMethod:
          PaymentMethod.fromValue(map['paymentMethod']?.toString()),
      vendorName: map['vendorName']?.toString(),
      referenceNumber: map['referenceNumber']?.toString(),
      receiptPath: map['receiptPath']?.toString(),
      notes: map['notes']?.toString(),
      recordedBy: (map['recordedBy'] ?? '').toString(),
      isArchived: map['isArchived'] == true,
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
      'category': category.value,
      'title': title,
      'amount': amount,
      'expenseDate': expenseDate.toIso8601String(),
      'monthKey': monthKey,
      'paymentMethod': paymentMethod.value,
      'vendorName': vendorName,
      'referenceNumber': referenceNumber,
      'receiptPath': receiptPath,
      'notes': notes,
      'recordedBy': recordedBy,
      'isArchived': isArchived,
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
