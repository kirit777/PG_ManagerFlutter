import 'package:equatable/equatable.dart';

enum TenantStatus {
  active('active', 'Active'),
  reserved('reserved', 'Reserved'),
  checkedOut('checked_out', 'Checked Out');

  const TenantStatus(this.value, this.label);

  final String value;
  final String label;

  static TenantStatus fromValue(String? raw) {
    return TenantStatus.values.firstWhere(
      (s) => s.value == raw?.toLowerCase().trim(),
      orElse: () => TenantStatus.active,
    );
  }
}

enum IdentityDocType {
  aadhaar('aadhaar', 'Aadhaar Card'),
  pan('pan', 'PAN Card'),
  passport('passport', 'Passport'),
  voterId('voter_id', 'Voter ID'),
  drivingLicense('driving_license', 'Driving License');

  const IdentityDocType(this.value, this.label);

  final String value;
  final String label;

  static IdentityDocType fromValue(String? raw) {
    return IdentityDocType.values.firstWhere(
      (d) => d.value == raw?.toLowerCase().trim(),
      orElse: () => IdentityDocType.aadhaar,
    );
  }
}

enum PoliceVerificationStatus {
  notStarted('not_started', 'Not Started'),
  submitted('submitted', 'Submitted'),
  verified('verified', 'Verified'),
  rejected('rejected', 'Rejected');

  const PoliceVerificationStatus(this.value, this.label);

  final String value;
  final String label;

  static PoliceVerificationStatus fromValue(String? raw) {
    return PoliceVerificationStatus.values.firstWhere(
      (p) => p.value == raw?.toLowerCase().trim(),
      orElse: () => PoliceVerificationStatus.notStarted,
    );
  }
}

enum TenantDocumentCategory {
  profilePhoto('profile_photo', 'Profile Photo'),
  identityProof('identity_proof', 'Identity Proof'),
  policeVerification('police_verification', 'Police Verification'),
  rentalAgreement('rental_agreement', 'Rental Agreement'),
  other('other', 'Other Document');

  const TenantDocumentCategory(this.value, this.label);

  final String value;
  final String label;

  static TenantDocumentCategory fromValue(String? raw) {
    return TenantDocumentCategory.values.firstWhere(
      (c) => c.value == raw?.toLowerCase().trim(),
      orElse: () => TenantDocumentCategory.identityProof,
    );
  }
}

class TenantDocumentItem extends Equatable {
  const TenantDocumentItem({
    required this.id,
    required this.businessId,
    required this.tenantId,
    required this.category,
    required this.title,
    required this.storagePath,
    required this.uploadedBy,
    required this.uploadedAt,
    this.isVerified = false,
  });

  final String id;
  final String businessId;
  final String tenantId;
  final TenantDocumentCategory category;
  final String title;
  final String storagePath;
  final String uploadedBy;
  final DateTime uploadedAt;
  final bool isVerified;

  @override
  List<Object?> get props => [
        id,
        businessId,
        tenantId,
        category,
        title,
        storagePath,
        uploadedBy,
        uploadedAt,
        isVerified,
      ];
}

class TenantActivityEntry extends Equatable {
  const TenantActivityEntry({
    required this.id,
    required this.tenantId,
    required this.title,
    required this.details,
    required this.actorName,
    required this.createdAt,
  });

  final String id;
  final String tenantId;
  final String title;
  final String details;
  final String actorName;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
        id,
        tenantId,
        title,
        details,
        actorName,
        createdAt,
      ];
}

class TenantPaymentSummaryItem extends Equatable {
  const TenantPaymentSummaryItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.status,
    required this.date,
    this.method,
  });

  final String id;
  final String title;
  final double amount;
  final String status;
  final DateTime date;
  final String? method;

  @override
  List<Object?> get props => [id, title, amount, status, date, method];
}

class PgTenant extends Equatable {
  const PgTenant({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.propertyName,
    required this.roomId,
    required this.roomNumber,
    required this.bedId,
    required this.bedNumber,
    required this.fullName,
    required this.phone,
    required this.permanentAddress,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.identityDocType,
    required this.identityDocNumber,
    required this.joiningDate,
    required this.monthlyRent,
    required this.securityDeposit,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.photoPath,
    this.email,
    this.dateOfBirth,
    this.guardianName,
    this.guardianPhone,
    this.guardianRelation,
    this.policeVerificationStatus = PoliceVerificationStatus.notStarted,
    this.agreementNotes,
    this.expectedLeavingDate,
    this.actualLeavingDate,
    this.depositRefunded = false,
    this.checkoutNotes,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String propertyName;
  final String roomId;
  final String roomNumber;
  final String bedId;
  final String bedNumber;
  final String? photoPath;
  final String fullName;
  final String phone;
  final String? email;
  final DateTime? dateOfBirth;
  final String permanentAddress;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String? guardianName;
  final String? guardianPhone;
  final String? guardianRelation;
  final IdentityDocType identityDocType;
  final String identityDocNumber;
  final PoliceVerificationStatus policeVerificationStatus;
  final String? agreementNotes;
  final DateTime joiningDate;
  final DateTime? expectedLeavingDate;
  final DateTime? actualLeavingDate;
  final double monthlyRent;
  final double securityDeposit;
  final bool depositRefunded;
  final String? checkoutNotes;
  final TenantStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isActive => status == TenantStatus.active;

  String get roomBedLabel => 'Room $roomNumber • $bedNumber';

  String get maskedIdNumber {
    final clean = identityDocNumber.replaceAll(RegExp(r'\s+'), '');
    if (clean.length <= 4) return 'XXXX';
    final lastFour = clean.substring(clean.length - 4);
    return 'XXXX-XXXX-$lastFour';
  }

  PgTenant copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    String? propertyName,
    String? roomId,
    String? roomNumber,
    String? bedId,
    String? bedNumber,
    String? photoPath,
    bool clearPhoto = false,
    String? fullName,
    String? phone,
    String? email,
    DateTime? dateOfBirth,
    String? permanentAddress,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? guardianName,
    String? guardianPhone,
    String? guardianRelation,
    IdentityDocType? identityDocType,
    String? identityDocNumber,
    PoliceVerificationStatus? policeVerificationStatus,
    String? agreementNotes,
    DateTime? joiningDate,
    DateTime? expectedLeavingDate,
    DateTime? actualLeavingDate,
    double? monthlyRent,
    double? securityDeposit,
    bool? depositRefunded,
    String? checkoutNotes,
    TenantStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgTenant(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: propertyId ?? this.propertyId,
      propertyName: propertyName ?? this.propertyName,
      roomId: roomId ?? this.roomId,
      roomNumber: roomNumber ?? this.roomNumber,
      bedId: bedId ?? this.bedId,
      bedNumber: bedNumber ?? this.bedNumber,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      permanentAddress: permanentAddress ?? this.permanentAddress,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
      guardianName: guardianName ?? this.guardianName,
      guardianPhone: guardianPhone ?? this.guardianPhone,
      guardianRelation: guardianRelation ?? this.guardianRelation,
      identityDocType: identityDocType ?? this.identityDocType,
      identityDocNumber: identityDocNumber ?? this.identityDocNumber,
      policeVerificationStatus:
          policeVerificationStatus ?? this.policeVerificationStatus,
      agreementNotes: agreementNotes ?? this.agreementNotes,
      joiningDate: joiningDate ?? this.joiningDate,
      expectedLeavingDate: expectedLeavingDate ?? this.expectedLeavingDate,
      actualLeavingDate: actualLeavingDate ?? this.actualLeavingDate,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      securityDeposit: securityDeposit ?? this.securityDeposit,
      depositRefunded: depositRefunded ?? this.depositRefunded,
      checkoutNotes: checkoutNotes ?? this.checkoutNotes,
      status: status ?? this.status,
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
        roomId,
        roomNumber,
        bedId,
        bedNumber,
        photoPath,
        fullName,
        phone,
        email,
        dateOfBirth,
        permanentAddress,
        emergencyContactName,
        emergencyContactPhone,
        guardianName,
        guardianPhone,
        guardianRelation,
        identityDocType,
        identityDocNumber,
        policeVerificationStatus,
        agreementNotes,
        joiningDate,
        expectedLeavingDate,
        actualLeavingDate,
        monthlyRent,
        securityDeposit,
        depositRefunded,
        checkoutNotes,
        status,
        createdAt,
        updatedAt,
      ];
}
