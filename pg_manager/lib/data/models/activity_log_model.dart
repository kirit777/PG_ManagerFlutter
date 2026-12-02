import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';

class ActivityLogModel extends ActivityLog {
  const ActivityLogModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.propertyName,
    required super.type,
    required super.title,
    required super.subtitle,
    required super.actorName,
    required super.createdAt,
    super.amount,
  });

  factory ActivityLogModel.fromEntity(ActivityLog entity) {
    return ActivityLogModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      propertyName: entity.propertyName,
      type: entity.type,
      title: entity.title,
      subtitle: entity.subtitle,
      amount: entity.amount,
      actorName: entity.actorName,
      createdAt: entity.createdAt,
    );
  }

  factory ActivityLogModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawAmount = map['amount'];
    return ActivityLogModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      propertyName: (map['propertyName'] ?? '').toString(),
      type: ActivityType.fromValue(map['type']?.toString()),
      title: (map['title'] ?? '').toString(),
      subtitle: (map['subtitle'] ?? '').toString(),
      amount: rawAmount is num
          ? rawAmount.toDouble()
          : double.tryParse(rawAmount?.toString() ?? ''),
      actorName: (map['actorName'] ?? '').toString(),
      createdAt: _parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'propertyName': propertyName,
      'type': type.value,
      'title': title,
      'subtitle': subtitle,
      'amount': amount,
      'actorName': actorName,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'propertyName': propertyName,
      'type': type.value,
      'title': title,
      'subtitle': subtitle,
      'amount': amount,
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
