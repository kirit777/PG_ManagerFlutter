import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/room_bed_history.dart';

class RoomBedHistoryModel extends RoomBedHistory {
  const RoomBedHistoryModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.roomId,
    required super.roomNumber,
    required super.title,
    required super.details,
    required super.actorName,
    required super.createdAt,
    super.bedId,
    super.bedNumber,
  });

  factory RoomBedHistoryModel.fromEntity(RoomBedHistory entity) {
    return RoomBedHistoryModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      roomId: entity.roomId,
      roomNumber: entity.roomNumber,
      bedId: entity.bedId,
      bedNumber: entity.bedNumber,
      title: entity.title,
      details: entity.details,
      actorName: entity.actorName,
      createdAt: entity.createdAt,
    );
  }

  factory RoomBedHistoryModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return RoomBedHistoryModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      roomId: (map['roomId'] ?? '').toString(),
      roomNumber: (map['roomNumber'] ?? '').toString(),
      bedId: map['bedId']?.toString(),
      bedNumber: map['bedNumber']?.toString(),
      title: (map['title'] ?? '').toString(),
      details: (map['details'] ?? '').toString(),
      actorName: (map['actorName'] ?? '').toString(),
      createdAt: _parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'roomId': roomId,
      'roomNumber': roomNumber,
      'bedId': bedId,
      'bedNumber': bedNumber,
      'title': title,
      'details': details,
      'actorName': actorName,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'roomId': roomId,
      'roomNumber': roomNumber,
      'bedId': bedId,
      'bedNumber': bedNumber,
      'title': title,
      'details': details,
      'actorName': actorName,
      'createdAt': Timestamp.fromDate(createdAt),
    };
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
