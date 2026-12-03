import 'package:equatable/equatable.dart';

enum VisitorPurpose {
  guest('guest', 'Guest / Friend'),
  family('family', 'Parent / Family'),
  delivery('delivery', 'Delivery / Courier'),
  technician('technician', 'Technician / Repair'),
  inspection('inspection', 'Room Inspection');

  const VisitorPurpose(this.value, this.label);

  final String value;
  final String label;

  static VisitorPurpose fromValue(String? raw) {
    return VisitorPurpose.values.firstWhere(
      (p) => p.value == raw?.toLowerCase().trim(),
      orElse: () => VisitorPurpose.guest,
    );
  }
}

class PgVisitor extends Equatable {
  const PgVisitor({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.propertyName,
    required this.visitorName,
    required this.visitorPhone,
    required this.purpose,
    required this.checkInTime,
    required this.loggedBy,
    required this.createdAt,
    required this.updatedAt,
    this.roomNumber,
    this.hostTenantName,
    this.idProofLastFour,
    this.notes,
    this.checkOutTime,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String propertyName;
  final String visitorName;
  final String visitorPhone;
  final VisitorPurpose purpose;
  final String? roomNumber;
  final String? hostTenantName;
  final String? idProofLastFour;
  final String? notes;
  final DateTime checkInTime;
  final DateTime? checkOutTime;
  final String loggedBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isInside => checkOutTime == null;

  PgVisitor copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    String? propertyName,
    String? visitorName,
    String? visitorPhone,
    VisitorPurpose? purpose,
    String? roomNumber,
    String? hostTenantName,
    String? idProofLastFour,
    String? notes,
    DateTime? checkInTime,
    DateTime? checkOutTime,
    String? loggedBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgVisitor(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: propertyId ?? this.propertyId,
      propertyName: propertyName ?? this.propertyName,
      visitorName: visitorName ?? this.visitorName,
      visitorPhone: visitorPhone ?? this.visitorPhone,
      purpose: purpose ?? this.purpose,
      roomNumber: roomNumber ?? this.roomNumber,
      hostTenantName: hostTenantName ?? this.hostTenantName,
      idProofLastFour: idProofLastFour ?? this.idProofLastFour,
      notes: notes ?? this.notes,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      loggedBy: loggedBy ?? this.loggedBy,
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
        visitorName,
        visitorPhone,
        purpose,
        roomNumber,
        hostTenantName,
        idProofLastFour,
        notes,
        checkInTime,
        checkOutTime,
        loggedBy,
        createdAt,
        updatedAt,
      ];
}
