import 'package:equatable/equatable.dart';

enum BedStatus {
  available('available', 'Available'),
  occupied('occupied', 'Occupied'),
  reserved('reserved', 'Reserved'),
  maintenance('maintenance', 'Maintenance');

  const BedStatus(this.value, this.label);

  final String value;
  final String label;

  static BedStatus fromValue(String? raw) {
    return BedStatus.values.firstWhere(
      (s) => s.value == raw?.toLowerCase().trim(),
      orElse: () => BedStatus.available,
    );
  }
}

class PgBed extends Equatable {
  const PgBed({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.roomId,
    required this.roomNumber,
    required this.bedNumber,
    required this.monthlyRent,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.tenantId,
    this.tenantName,
    this.tenantPhone,
    this.notes,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String roomId;
  final String roomNumber;
  final String bedNumber;
  final double monthlyRent;
  final BedStatus status;
  final String? tenantId;
  final String? tenantName;
  final String? tenantPhone;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOccupied => status == BedStatus.occupied;
  bool get isAvailable => status == BedStatus.available;
  bool get isProtectedFromDeletion =>
      status == BedStatus.occupied || status == BedStatus.reserved;

  PgBed copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    String? roomId,
    String? roomNumber,
    String? bedNumber,
    double? monthlyRent,
    BedStatus? status,
    String? tenantId,
    bool clearTenant = false,
    String? tenantName,
    String? tenantPhone,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgBed(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: propertyId ?? this.propertyId,
      roomId: roomId ?? this.roomId,
      roomNumber: roomNumber ?? this.roomNumber,
      bedNumber: bedNumber ?? this.bedNumber,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      status: status ?? this.status,
      tenantId: clearTenant ? null : (tenantId ?? this.tenantId),
      tenantName: clearTenant ? null : (tenantName ?? this.tenantName),
      tenantPhone: clearTenant ? null : (tenantPhone ?? this.tenantPhone),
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
        roomId,
        roomNumber,
        bedNumber,
        monthlyRent,
        status,
        tenantId,
        tenantName,
        tenantPhone,
        notes,
        createdAt,
        updatedAt,
      ];
}
