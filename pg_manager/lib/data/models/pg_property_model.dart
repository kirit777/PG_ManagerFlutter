import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';

class PgPropertyModel extends PgProperty {
  const PgPropertyModel({
    required super.id,
    required super.businessId,
    required super.name,
    required super.address,
    required super.city,
    required super.state,
    required super.postalCode,
    required super.contactNumber,
    required super.totalFloors,
    required super.createdAt,
    required super.updatedAt,
    super.pgCategory,
    super.imageUrl,
    super.latitude,
    super.longitude,
    super.description,
    super.openingDate,
    super.billingDayOfMonth,
    super.gracePeriodDays,
    super.lateFeeAmount,
    super.noticePeriodDays,
    super.isArchived,
  });

  factory PgPropertyModel.fromEntity(PgProperty entity) {
    return PgPropertyModel(
      id: entity.id,
      businessId: entity.businessId,
      name: entity.name,
      address: entity.address,
      city: entity.city,
      state: entity.state,
      postalCode: entity.postalCode,
      contactNumber: entity.contactNumber,
      totalFloors: entity.totalFloors,
      pgCategory: entity.pgCategory,
      imageUrl: entity.imageUrl,
      latitude: entity.latitude,
      longitude: entity.longitude,
      description: entity.description,
      openingDate: entity.openingDate,
      billingDayOfMonth: entity.billingDayOfMonth,
      gracePeriodDays: entity.gracePeriodDays,
      lateFeeAmount: entity.lateFeeAmount,
      noticePeriodDays: entity.noticePeriodDays,
      isArchived: entity.isArchived,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory PgPropertyModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return PgPropertyModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      city: (map['city'] ?? '').toString(),
      state: (map['state'] ?? '').toString(),
      postalCode: (map['postalCode'] ?? '').toString(),
      contactNumber: (map['contactNumber'] ?? '').toString(),
      totalFloors: _parseInt(map['totalFloors'], fallback: 1),
      pgCategory: PgCategory.fromValue(map['pgCategory']?.toString()),
      imageUrl: map['imageUrl']?.toString(),
      latitude: _parseDouble(map['latitude']),
      longitude: _parseDouble(map['longitude']),
      description: map['description']?.toString(),
      openingDate: _parseNullableDate(map['openingDate']),
      billingDayOfMonth: _parseInt(map['billingDayOfMonth'], fallback: 1),
      gracePeriodDays: _parseInt(map['gracePeriodDays'], fallback: 5),
      lateFeeAmount: _parseDouble(map['lateFeeAmount']) ?? 0,
      noticePeriodDays: _parseInt(map['noticePeriodDays'], fallback: 30),
      isArchived: map['isArchived'] == true,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'name': name,
      'address': address,
      'city': city,
      'state': state,
      'postalCode': postalCode,
      'contactNumber': contactNumber,
      'totalFloors': totalFloors,
      'pgCategory': pgCategory.value,
      'imageUrl': imageUrl,
      'latitude': latitude,
      'longitude': longitude,
      'description': description,
      'openingDate': openingDate?.toIso8601String(),
      'billingDayOfMonth': billingDayOfMonth,
      'gracePeriodDays': gracePeriodDays,
      'lateFeeAmount': lateFeeAmount,
      'noticePeriodDays': noticePeriodDays,
      'isArchived': isArchived,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'name': name,
      'address': address,
      'city': city,
      'state': state,
      'postalCode': postalCode,
      'contactNumber': contactNumber,
      'totalFloors': totalFloors,
      'pgCategory': pgCategory.value,
      'imageUrl': imageUrl,
      'latitude': latitude,
      'longitude': longitude,
      'description': description,
      'openingDate':
          openingDate != null ? Timestamp.fromDate(openingDate!) : null,
      'billingDayOfMonth': billingDayOfMonth,
      'gracePeriodDays': gracePeriodDays,
      'lateFeeAmount': lateFeeAmount,
      'noticePeriodDays': noticePeriodDays,
      'isArchived': isArchived,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static int _parseInt(dynamic raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  static double? _parseDouble(dynamic raw) {
    if (raw == null) return null;
    if (raw is double) return raw;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }

  static DateTime _parseDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    return DateTime.now();
  }

  static DateTime? _parseNullableDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw);
    }
    return null;
  }
}
