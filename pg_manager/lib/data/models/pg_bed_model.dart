import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';

class PgBedModel extends PgBed {
  const PgBedModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.roomId,
    required super.roomNumber,
    required super.bedNumber,
    required super.monthlyRent,
    required super.status,
    required super.createdAt,
    required super.updatedAt,
    super.tenantId,
    super.tenantName,
    super.tenantPhone,
    super.notes,
  });

  factory PgBedModel.fromEntity(PgBed entity) {
    return PgBedModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      roomId: entity.roomId,
      roomNumber: entity.roomNumber,
      bedNumber: entity.bedNumber,
      monthlyRent: entity.monthlyRent,
      status: entity.status,
      tenantId: entity.tenantId,
      tenantName: entity.tenantName,
      tenantPhone: entity.tenantPhone,
      notes: entity.notes,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory PgBedModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return PgBedModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      roomId: (map['roomId'] ?? '').toString(),
      roomNumber: (map['roomNumber'] ?? '').toString(),
      bedNumber: (map['bedNumber'] ?? '').toString(),
      monthlyRent: _parseDouble(map['monthlyRent']),
      status: BedStatus.fromValue(map['status']?.toString()),
      tenantId: map['tenantId']?.toString(),
      tenantName: map['tenantName']?.toString(),
      tenantPhone: map['tenantPhone']?.toString(),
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
      'roomId': roomId,
      'roomNumber': roomNumber,
      'bedNumber': bedNumber,
      'monthlyRent': monthlyRent,
      'status': status.value,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'tenantPhone': tenantPhone,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'roomId': roomId,
      'roomNumber': roomNumber,
      'bedNumber': bedNumber,
      'monthlyRent': monthlyRent,
      'status': status.value,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'tenantPhone': tenantPhone,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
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
