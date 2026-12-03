import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/pg_notice.dart';
import 'package:pg_manager/domain/entities/pg_visitor.dart';

typedef JsonMap = Map<String, dynamic>;

class PgNoticeModel extends PgNotice {
  const PgNoticeModel({
    required super.id,
    required super.businessId,
    required super.title,
    required super.message,
    required super.category,
    required super.publishedBy,
    required super.createdAt,
    required super.updatedAt,
    super.propertyId,
    super.propertyName,
    super.isPinned,
  });

  factory PgNoticeModel.fromEntity(PgNotice entity) {
    return PgNoticeModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      propertyName: entity.propertyName,
      title: entity.title,
      message: entity.message,
      category: entity.category,
      isPinned: entity.isPinned,
      publishedBy: entity.publishedBy,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory PgNoticeModel.fromMap(JsonMap map, {String? docId}) {
    final rawPropId = map['propertyId']?.toString();
    return PgNoticeModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId:
          (rawPropId == null || rawPropId.isEmpty) ? null : rawPropId,
      propertyName: (map['propertyName'] ?? 'All Locations').toString(),
      title: (map['title'] ?? '').toString(),
      message: (map['message'] ?? '').toString(),
      category: NoticeCategory.fromValue(map['category']?.toString()),
      isPinned: map['isPinned'] == true,
      publishedBy: (map['publishedBy'] ?? '').toString(),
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
      'title': title,
      'message': message,
      'category': category.value,
      'isPinned': isPinned,
      'publishedBy': publishedBy,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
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

class PgVisitorModel extends PgVisitor {
  const PgVisitorModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.propertyName,
    required super.visitorName,
    required super.visitorPhone,
    required super.purpose,
    required super.checkInTime,
    required super.loggedBy,
    required super.createdAt,
    required super.updatedAt,
    super.roomNumber,
    super.hostTenantName,
    super.idProofLastFour,
    super.notes,
    super.checkOutTime,
  });

  factory PgVisitorModel.fromMap(JsonMap map, {String? docId}) {
    final rawOut = map['checkOutTime']?.toString();
    return PgVisitorModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      propertyName: (map['propertyName'] ?? '').toString(),
      visitorName: (map['visitorName'] ?? '').toString(),
      visitorPhone: (map['visitorPhone'] ?? '').toString(),
      purpose: VisitorPurpose.fromValue(map['purpose']?.toString()),
      roomNumber: map['roomNumber']?.toString(),
      hostTenantName: map['hostTenantName']?.toString(),
      idProofLastFour: map['idProofLastFour']?.toString(),
      notes: map['notes']?.toString(),
      checkInTime: PgNoticeModel._parseDate(map['checkInTime']),
      checkOutTime: (rawOut == null || rawOut.isEmpty)
          ? null
          : DateTime.tryParse(rawOut),
      loggedBy: (map['loggedBy'] ?? '').toString(),
      createdAt: PgNoticeModel._parseDate(map['createdAt']),
      updatedAt: PgNoticeModel._parseDate(map['updatedAt']),
    );
  }

  JsonMap toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'propertyName': propertyName,
      'visitorName': visitorName,
      'visitorPhone': visitorPhone,
      'purpose': purpose.value,
      'roomNumber': roomNumber,
      'hostTenantName': hostTenantName,
      'idProofLastFour': idProofLastFour,
      'notes': notes,
      'checkInTime': checkInTime.toIso8601String(),
      'checkOutTime': checkOutTime?.toIso8601String(),
      'loggedBy': loggedBy,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
