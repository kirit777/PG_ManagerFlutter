import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';

class PgTenantModel extends PgTenant {
  const PgTenantModel({
    required super.id,
    required super.businessId,
    required super.propertyId,
    required super.propertyName,
    required super.roomId,
    required super.roomNumber,
    required super.bedId,
    required super.bedNumber,
    required super.fullName,
    required super.phone,
    required super.permanentAddress,
    required super.emergencyContactName,
    required super.emergencyContactPhone,
    required super.identityDocType,
    required super.identityDocNumber,
    required super.joiningDate,
    required super.monthlyRent,
    required super.securityDeposit,
    required super.status,
    required super.createdAt,
    required super.updatedAt,
    super.photoPath,
    super.email,
    super.dateOfBirth,
    super.guardianName,
    super.guardianPhone,
    super.guardianRelation,
    super.policeVerificationStatus,
    super.agreementNotes,
    super.expectedLeavingDate,
    super.actualLeavingDate,
    super.depositRefunded,
    super.checkoutNotes,
  });

  factory PgTenantModel.fromEntity(PgTenant entity) {
    return PgTenantModel(
      id: entity.id,
      businessId: entity.businessId,
      propertyId: entity.propertyId,
      propertyName: entity.propertyName,
      roomId: entity.roomId,
      roomNumber: entity.roomNumber,
      bedId: entity.bedId,
      bedNumber: entity.bedNumber,
      photoPath: entity.photoPath,
      fullName: entity.fullName,
      phone: entity.phone,
      email: entity.email,
      dateOfBirth: entity.dateOfBirth,
      permanentAddress: entity.permanentAddress,
      emergencyContactName: entity.emergencyContactName,
      emergencyContactPhone: entity.emergencyContactPhone,
      guardianName: entity.guardianName,
      guardianPhone: entity.guardianPhone,
      guardianRelation: entity.guardianRelation,
      identityDocType: entity.identityDocType,
      identityDocNumber: entity.identityDocNumber,
      policeVerificationStatus: entity.policeVerificationStatus,
      agreementNotes: entity.agreementNotes,
      joiningDate: entity.joiningDate,
      expectedLeavingDate: entity.expectedLeavingDate,
      actualLeavingDate: entity.actualLeavingDate,
      monthlyRent: entity.monthlyRent,
      securityDeposit: entity.securityDeposit,
      depositRefunded: entity.depositRefunded,
      checkoutNotes: entity.checkoutNotes,
      status: entity.status,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory PgTenantModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return PgTenantModel(
      id: (docId ?? map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      propertyId: (map['propertyId'] ?? '').toString(),
      propertyName: (map['propertyName'] ?? '').toString(),
      roomId: (map['roomId'] ?? '').toString(),
      roomNumber: (map['roomNumber'] ?? '').toString(),
      bedId: (map['bedId'] ?? '').toString(),
      bedNumber: (map['bedNumber'] ?? '').toString(),
      photoPath: map['photoPath']?.toString(),
      fullName: (map['fullName'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      email: map['email']?.toString(),
      dateOfBirth: _parseNullableDate(map['dateOfBirth']),
      permanentAddress: (map['permanentAddress'] ?? '').toString(),
      emergencyContactName: (map['emergencyContactName'] ?? '').toString(),
      emergencyContactPhone: (map['emergencyContactPhone'] ?? '').toString(),
      guardianName: map['guardianName']?.toString(),
      guardianPhone: map['guardianPhone']?.toString(),
      guardianRelation: map['guardianRelation']?.toString(),
      identityDocType:
          IdentityDocType.fromValue(map['identityDocType']?.toString()),
      identityDocNumber: (map['identityDocNumber'] ?? '').toString(),
      policeVerificationStatus: PoliceVerificationStatus.fromValue(
        map['policeVerificationStatus']?.toString(),
      ),
      agreementNotes: map['agreementNotes']?.toString(),
      joiningDate: _parseDate(map['joiningDate']),
      expectedLeavingDate: _parseNullableDate(map['expectedLeavingDate']),
      actualLeavingDate: _parseNullableDate(map['actualLeavingDate']),
      monthlyRent: _parseDouble(map['monthlyRent']),
      securityDeposit: _parseDouble(map['securityDeposit']),
      depositRefunded: map['depositRefunded'] == true,
      checkoutNotes: map['checkoutNotes']?.toString(),
      status: TenantStatus.fromValue(map['status']?.toString()),
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'propertyId': propertyId,
      'propertyName': propertyName,
      'roomId': roomId,
      'roomNumber': roomNumber,
      'bedId': bedId,
      'bedNumber': bedNumber,
      'photoPath': photoPath,
      'fullName': fullName,
      'phone': phone,
      'email': email,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'permanentAddress': permanentAddress,
      'emergencyContactName': emergencyContactName,
      'emergencyContactPhone': emergencyContactPhone,
      'guardianName': guardianName,
      'guardianPhone': guardianPhone,
      'guardianRelation': guardianRelation,
      'identityDocType': identityDocType.value,
      'identityDocNumber': identityDocNumber,
      'policeVerificationStatus': policeVerificationStatus.value,
      'agreementNotes': agreementNotes,
      'joiningDate': joiningDate.toIso8601String(),
      'expectedLeavingDate': expectedLeavingDate?.toIso8601String(),
      'actualLeavingDate': actualLeavingDate?.toIso8601String(),
      'monthlyRent': monthlyRent,
      'securityDeposit': securityDeposit,
      'depositRefunded': depositRefunded,
      'checkoutNotes': checkoutNotes,
      'status': status.value,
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

class TenantDocumentItemModel extends TenantDocumentItem {
  const TenantDocumentItemModel({
    required super.id,
    required super.businessId,
    required super.tenantId,
    required super.category,
    required super.title,
    required super.storagePath,
    required super.uploadedBy,
    required super.uploadedAt,
    super.isVerified,
  });

  factory TenantDocumentItemModel.fromMap(Map<String, dynamic> map) {
    return TenantDocumentItemModel(
      id: (map['id'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      tenantId: (map['tenantId'] ?? '').toString(),
      category: TenantDocumentCategory.fromValue(map['category']?.toString()),
      title: (map['title'] ?? '').toString(),
      storagePath: (map['storagePath'] ?? '').toString(),
      uploadedBy: (map['uploadedBy'] ?? '').toString(),
      uploadedAt: PgTenantModel._parseDate(map['uploadedAt']),
      isVerified: map['isVerified'] == true,
    );
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'businessId': businessId,
      'tenantId': tenantId,
      'category': category.value,
      'title': title,
      'storagePath': storagePath,
      'uploadedBy': uploadedBy,
      'uploadedAt': uploadedAt.toIso8601String(),
      'isVerified': isVerified,
    };
  }
}

class TenantActivityEntryModel extends TenantActivityEntry {
  const TenantActivityEntryModel({
    required super.id,
    required super.tenantId,
    required super.title,
    required super.details,
    required super.actorName,
    required super.createdAt,
  });

  factory TenantActivityEntryModel.fromMap(Map<String, dynamic> map) {
    return TenantActivityEntryModel(
      id: (map['id'] ?? '').toString(),
      tenantId: (map['tenantId'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      details: (map['details'] ?? '').toString(),
      actorName: (map['actorName'] ?? '').toString(),
      createdAt: PgTenantModel._parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'id': id,
      'tenantId': tenantId,
      'title': title,
      'details': details,
      'actorName': actorName,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
