import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';

class PgRoomModel extends PgRoom {
  const PgRoomModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.roomNumber,
    required super.floor,
    required super.sharingType,
    required super.isAc,
    required super.category,
    required super.monthlyRent,
    required super.bedCapacity,
    required super.createdAt,
    required super.updatedAt,
    super.customCategoryLabel,
    super.facilities,
    super.description,
    super.imageUrl,
    super.isArchived,
  });

  factory PgRoomModel.fromEntity(PgRoom entity) {
    return PgRoomModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      roomNumber: entity.roomNumber,
      floor: entity.floor,
      sharingType: entity.sharingType,
      isAc: entity.isAc,
      category: entity.category,
      customCategoryLabel: entity.customCategoryLabel,
      monthlyRent: entity.monthlyRent,
      bedCapacity: entity.bedCapacity,
      facilities: entity.facilities,
      description: entity.description,
      imageUrl: entity.imageUrl,
      isArchived: entity.isArchived,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory PgRoomModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawFacilities = map['facilities'];
    final facilitiesList = rawFacilities is Iterable
        ? rawFacilities.map((e) => e.toString()).toList()
        : const <String>[];

    return PgRoomModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      roomNumber: (map['roomNumber'] ?? '').toString(),
      floor: _parseInt(map['floor'], fallback: 0),
      sharingType: RoomSharingType.fromValue(map['sharingType']?.toString()),
      isAc: map['isAc'] == true,
      category: RoomCategory.fromValue(map['category']?.toString()),
      customCategoryLabel: map['customCategoryLabel']?.toString(),
      monthlyRent: _parseDouble(map['monthlyRent']),
      bedCapacity: _parseInt(map['bedCapacity'], fallback: 1),
      facilities: facilitiesList,
      description: map['description']?.toString(),
      imageUrl: map['imageUrl']?.toString(),
      isArchived: map['isArchived'] == true,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'roomNumber': roomNumber,
      'floor': floor,
      'sharingType': sharingType.value,
      'isAc': isAc,
      'category': category.value,
      'customCategoryLabel': customCategoryLabel,
      'monthlyRent': monthlyRent,
      'bedCapacity': bedCapacity,
      'facilities': facilities,
      'description': description,
      'imageUrl': imageUrl,
      'isArchived': isArchived,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'roomNumber': roomNumber,
      'floor': floor,
      'sharingType': sharingType.value,
      'isAc': isAc,
      'category': category.value,
      'customCategoryLabel': customCategoryLabel,
      'monthlyRent': monthlyRent,
      'bedCapacity': bedCapacity,
      'facilities': facilities,
      'description': description,
      'imageUrl': imageUrl,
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
