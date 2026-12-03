import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';

typedef JsonMap = Map<String, dynamic>;

class ComplaintNoteEntryModel extends ComplaintNoteEntry {
  const ComplaintNoteEntryModel({
    required super.id,
    required super.authorName,
    required super.note,
    required super.createdAt,
    super.statusSnapshot,
  });

  factory ComplaintNoteEntryModel.fromEntity(ComplaintNoteEntry entity) {
    return ComplaintNoteEntryModel(
      id: entity.id,
      authorName: entity.authorName,
      note: entity.note,
      statusSnapshot: entity.statusSnapshot,
      createdAt: entity.createdAt,
    );
  }

  factory ComplaintNoteEntryModel.fromMap(JsonMap map) {
    final rawStatus = map['statusSnapshot']?.toString();
    return ComplaintNoteEntryModel(
      id: (map['id'] ?? '').toString(),
      authorName: (map['authorName'] ?? '').toString(),
      note: (map['note'] ?? '').toString(),
      statusSnapshot: (rawStatus == null || rawStatus.isEmpty)
          ? null
          : ComplaintStatus.fromValue(rawStatus),
      createdAt: PgComplaintModel._parseDate(map['createdAt']),
    );
  }

  JsonMap toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'authorName': authorName,
      'note': note,
      'statusSnapshot': statusSnapshot?.value,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class PgComplaintModel extends PgComplaint {
  const PgComplaintModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.propertyName,
    required super.category,
    required super.title,
    required super.description,
    required super.priority,
    required super.status,
    required super.createdAt,
    required super.updatedAt,
    super.roomId,
    super.roomNumber,
    super.bedId,
    super.bedNumber,
    super.tenantId,
    super.tenantName,
    super.imagePaths,
    super.assignedEmployeeId,
    super.assignedEmployeeName,
    super.expectedCompletionDate,
    super.resolvedDate,
    super.repairCost,
    super.resolutionDetails,
    super.repairNotes,
  });

  factory PgComplaintModel.fromEntity(PgComplaint entity) {
    return PgComplaintModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      propertyName: entity.propertyName,
      roomId: entity.roomId,
      roomNumber: entity.roomNumber,
      bedId: entity.bedId,
      bedNumber: entity.bedNumber,
      tenantId: entity.tenantId,
      tenantName: entity.tenantName,
      category: entity.category,
      title: entity.title,
      description: entity.description,
      imagePaths: entity.imagePaths,
      priority: entity.priority,
      status: entity.status,
      assignedEmployeeId: entity.assignedEmployeeId,
      assignedEmployeeName: entity.assignedEmployeeName,
      expectedCompletionDate: entity.expectedCompletionDate,
      resolvedDate: entity.resolvedDate,
      repairCost: entity.repairCost,
      resolutionDetails: entity.resolutionDetails,
      repairNotes: entity.repairNotes,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory PgComplaintModel.fromMap(JsonMap map, {String? docId}) {
    final rawImages = map['imagePaths'];
    final images = rawImages is Iterable
        ? rawImages.map((e) => e.toString()).toList()
        : const <String>[];

    final rawNotes = map['repairNotes'];
    final notes = rawNotes is Iterable
        ? rawNotes
            .whereType<JsonMap>()
            .map(ComplaintNoteEntryModel.fromMap)
            .toList()
        : const <ComplaintNoteEntry>[];

    return PgComplaintModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      propertyName: (map['propertyName'] ?? '').toString(),
      roomId: map['roomId']?.toString(),
      roomNumber: map['roomNumber']?.toString(),
      bedId: map['bedId']?.toString(),
      bedNumber: map['bedNumber']?.toString(),
      tenantId: map['tenantId']?.toString(),
      tenantName: map['tenantName']?.toString(),
      category: ComplaintCategory.fromValue(map['category']?.toString()),
      title: (map['title'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      imagePaths: images,
      priority: ComplaintPriority.fromValue(map['priority']?.toString()),
      status: ComplaintStatus.fromValue(map['status']?.toString()),
      assignedEmployeeId: map['assignedEmployeeId']?.toString(),
      assignedEmployeeName: map['assignedEmployeeName']?.toString(),
      expectedCompletionDate:
          _parseNullableDate(map['expectedCompletionDate']),
      resolvedDate: _parseNullableDate(map['resolvedDate']),
      repairCost: _parseDouble(map['repairCost']),
      resolutionDetails: map['resolutionDetails']?.toString(),
      repairNotes: notes,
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
      'roomId': roomId,
      'roomNumber': roomNumber,
      'bedId': bedId,
      'bedNumber': bedNumber,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'category': category.value,
      'title': title,
      'description': description,
      'imagePaths': imagePaths,
      'priority': priority.value,
      'status': status.value,
      'assignedEmployeeId': assignedEmployeeId,
      'assignedEmployeeName': assignedEmployeeName,
      'expectedCompletionDate': expectedCompletionDate?.toIso8601String(),
      'resolvedDate': resolvedDate?.toIso8601String(),
      'repairCost': repairCost,
      'resolutionDetails': resolutionDetails,
      'repairNotes': repairNotes
          .map((e) => ComplaintNoteEntryModel.fromEntity(e).toCacheMap())
          .toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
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
