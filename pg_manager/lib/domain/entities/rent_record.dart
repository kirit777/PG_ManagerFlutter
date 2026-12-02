import 'package:equatable/equatable.dart';

enum RentStatus {
  paid('paid', 'Paid'),
  partiallyPaid('partially_paid', 'Partially Paid'),
  pending('pending', 'Pending'),
  overdue('overdue', 'Overdue');

  const RentStatus(this.value, this.label);

  final String value;
  final String label;

  static RentStatus fromValue(String? raw) {
    return RentStatus.values.firstWhere(
      (s) => s.value == raw?.toLowerCase().trim(),
      orElse: () => RentStatus.pending,
    );
  }
}

enum PaymentMethod {
  upi('upi', 'UPI'),
  cash('cash', 'Cash'),
  bankTransfer('bank_transfer', 'Bank Transfer'),
  card('card', 'Card'),
  cheque('cheque', 'Cheque');

  const PaymentMethod(this.value, this.label);

  final String value;
  final String label;

  static PaymentMethod fromValue(String? raw) {
    return PaymentMethod.values.firstWhere(
      (m) => m.value == raw?.toLowerCase().trim(),
      orElse: () => PaymentMethod.upi,
    );
  }
}

class RentRecord extends Equatable {
  const RentRecord({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.propertyName,
    required this.tenantId,
    required this.tenantName,
    required this.tenantPhone,
    required this.roomNumber,
    required this.bedNumber,
    required this.billingMonth,
    required this.baseRent,
    required this.paidAmount,
    required this.dueAmount,
    required this.dueDate,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.discountAmount = 0,
    this.lateFeeAmount = 0,
    this.advanceAdjusted = 0,
    this.paymentMethod,
    this.notes,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String propertyName;
  final String tenantId;
  final String tenantName;
  final String tenantPhone;
  final String roomNumber;
  final String bedNumber;
  final String billingMonth;
  final double baseRent;
  final double discountAmount;
  final double lateFeeAmount;
  final double advanceAdjusted;
  final double paidAmount;
  final double dueAmount;
  final DateTime dueDate;
  final RentStatus status;
  final PaymentMethod? paymentMethod;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get netPayable =>
      (baseRent - discountAmount + lateFeeAmount).clamp(0.0, double.infinity);

  bool get isSettled => dueAmount <= 0 && status == RentStatus.paid;

  String get roomBedLabel => 'Room $roomNumber • $bedNumber';

  RentRecord copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    String? propertyName,
    String? tenantId,
    String? tenantName,
    String? tenantPhone,
    String? roomNumber,
    String? bedNumber,
    String? billingMonth,
    double? baseRent,
    double? discountAmount,
    double? lateFeeAmount,
    double? advanceAdjusted,
    double? paidAmount,
    double? dueAmount,
    DateTime? dueDate,
    RentStatus? status,
    PaymentMethod? paymentMethod,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RentRecord(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: propertyId ?? this.propertyId,
      propertyName: propertyName ?? this.propertyName,
      tenantId: tenantId ?? this.tenantId,
      tenantName: tenantName ?? this.tenantName,
      tenantPhone: tenantPhone ?? this.tenantPhone,
      roomNumber: roomNumber ?? this.roomNumber,
      bedNumber: bedNumber ?? this.bedNumber,
      billingMonth: billingMonth ?? this.billingMonth,
      baseRent: baseRent ?? this.baseRent,
      discountAmount: discountAmount ?? this.discountAmount,
      lateFeeAmount: lateFeeAmount ?? this.lateFeeAmount,
      advanceAdjusted: advanceAdjusted ?? this.advanceAdjusted,
      paidAmount: paidAmount ?? this.paidAmount,
      dueAmount: dueAmount ?? this.dueAmount,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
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
        tenantId,
        tenantName,
        tenantPhone,
        roomNumber,
        bedNumber,
        billingMonth,
        baseRent,
        discountAmount,
        lateFeeAmount,
        advanceAdjusted,
        paidAmount,
        dueAmount,
        dueDate,
        status,
        paymentMethod,
        notes,
        createdAt,
        updatedAt,
      ];
}

class PaymentTransaction extends Equatable {
  const PaymentTransaction({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.propertyName,
    required this.rentRecordId,
    required this.tenantId,
    required this.tenantName,
    required this.roomNumber,
    required this.bedNumber,
    required this.billingMonth,
    required this.amount,
    required this.method,
    required this.paymentDate,
    required this.recordedBy,
    required this.createdAt,
    this.isAdvancePayment = false,
    this.referenceNumber,
    this.notes,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String propertyName;
  final String rentRecordId;
  final String tenantId;
  final String tenantName;
  final String roomNumber;
  final String bedNumber;
  final String billingMonth;
  final double amount;
  final PaymentMethod method;
  final bool isAdvancePayment;
  final DateTime paymentDate;
  final String? referenceNumber;
  final String? notes;
  final String recordedBy;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
        id,
        businessId,
        propertyId,
        propertyName,
        rentRecordId,
        tenantId,
        tenantName,
        roomNumber,
        bedNumber,
        billingMonth,
        amount,
        method,
        isAdvancePayment,
        paymentDate,
        referenceNumber,
        notes,
        recordedBy,
        createdAt,
      ];
}

class RentOverviewSummary extends Equatable {
  const RentOverviewSummary({
    required this.totalBilled,
    required this.totalCollected,
    required this.totalPending,
    required this.paidCount,
    required this.overdueCount,
  });

  const RentOverviewSummary.empty()
      : totalBilled = 0,
        totalCollected = 0,
        totalPending = 0,
        paidCount = 0,
        overdueCount = 0;

  final double totalBilled;
  final double totalCollected;
  final double totalPending;
  final int paidCount;
  final int overdueCount;

  @override
  List<Object?> get props => [
        totalBilled,
        totalCollected,
        totalPending,
        paidCount,
        overdueCount,
      ];
}
