import 'package:equatable/equatable.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';

enum ExpenseCategory {
  electricity('electricity', 'Electricity'),
  water('water', 'Water'),
  internet('internet', 'Internet & Wi-Fi'),
  food('food', 'Food & Kitchen'),
  maintenance('maintenance', 'Maintenance & Repairs'),
  cleaning('cleaning', 'Cleaning & Housekeeping'),
  staffWelfare('staff_welfare', 'Staff & Security'),
  propertyTax('property_tax', 'Property Tax & Bills'),
  other('other', 'Other');

  const ExpenseCategory(this.value, this.label);

  final String value;
  final String label;

  static ExpenseCategory fromValue(String? raw) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.value == raw?.toLowerCase().trim(),
      orElse: () => ExpenseCategory.other,
    );
  }
}

class PgExpense extends Equatable {
  const PgExpense({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.propertyName,
    required this.category,
    required this.title,
    required this.amount,
    required this.expenseDate,
    required this.monthKey,
    required this.paymentMethod,
    required this.recordedBy,
    required this.createdAt,
    required this.updatedAt,
    this.vendorName,
    this.referenceNumber,
    this.receiptPath,
    this.notes,
    this.isArchived = false,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String propertyName;
  final ExpenseCategory category;
  final String title;
  final double amount;
  final DateTime expenseDate;
  final String monthKey;
  final PaymentMethod paymentMethod;
  final String? vendorName;
  final String? referenceNumber;
  final String? receiptPath;
  final String? notes;
  final String recordedBy;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String monthKeyFromDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  PgExpense copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    String? propertyName,
    ExpenseCategory? category,
    String? title,
    double? amount,
    DateTime? expenseDate,
    String? monthKey,
    PaymentMethod? paymentMethod,
    String? vendorName,
    String? referenceNumber,
    String? receiptPath,
    bool clearReceipt = false,
    String? notes,
    String? recordedBy,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgExpense(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: propertyId ?? this.propertyId,
      propertyName: propertyName ?? this.propertyName,
      category: category ?? this.category,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      expenseDate: expenseDate ?? this.expenseDate,
      monthKey: monthKey ?? this.monthKey,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      vendorName: vendorName ?? this.vendorName,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      receiptPath: clearReceipt ? null : (receiptPath ?? this.receiptPath),
      notes: notes ?? this.notes,
      recordedBy: recordedBy ?? this.recordedBy,
      isArchived: isArchived ?? this.isArchived,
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
        category,
        title,
        amount,
        expenseDate,
        monthKey,
        paymentMethod,
        vendorName,
        referenceNumber,
        receiptPath,
        notes,
        recordedBy,
        isArchived,
        createdAt,
        updatedAt,
      ];
}

class ExpenseOverviewSummary extends Equatable {
  const ExpenseOverviewSummary({
    required this.totalExpenses,
    required this.transactionCount,
    required this.categoryTotals,
  });

  const ExpenseOverviewSummary.empty()
      : totalExpenses = 0,
        transactionCount = 0,
        categoryTotals = const <ExpenseCategory, double>{};

  final double totalExpenses;
  final int transactionCount;
  final Map<ExpenseCategory, double> categoryTotals;

  @override
  List<Object?> get props => [totalExpenses, transactionCount, categoryTotals];
}
