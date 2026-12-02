import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/domain/entities/app_user.dart';

class AppUserModel extends AppUser {
  const AppUserModel({
    required super.uid,
    required super.businessId,
    required super.fullName,
    required super.phone,
    required super.businessName,
    required super.role,
    required super.isPhoneVerified,
    required super.createdAt,
    required super.updatedAt,
    super.email,
    super.assignedPropertyIds,
    super.isActive,
    super.photoUrl,
  });

  factory AppUserModel.fromEntity(AppUser user) {
    return AppUserModel(
      uid: user.uid,
      businessId: user.businessId,
      fullName: user.fullName,
      phone: user.phone,
      email: user.email,
      businessName: user.businessName,
      role: user.role,
      assignedPropertyIds: user.assignedPropertyIds,
      isPhoneVerified: user.isPhoneVerified,
      isActive: user.isActive,
      photoUrl: user.photoUrl,
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    );
  }

  factory AppUserModel.fromMap(Map<String, dynamic> map) {
    final rawProps = map['assignedPropertyIds'];
    final propertyIds = rawProps is Iterable
        ? rawProps.map((e) => e.toString()).toList()
        : const <String>[];
    final rawEmail = map['email']?.toString().trim();

    return AppUserModel(
      uid: (map['uid'] ?? '').toString(),
      businessId: (map['businessId'] ?? '').toString(),
      fullName: (map['fullName'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      email: (rawEmail == null || rawEmail.isEmpty) ? null : rawEmail,
      businessName: (map['businessName'] ?? '').toString(),
      role: UserRole.fromValue(map['role']?.toString()),
      assignedPropertyIds: propertyIds,
      isPhoneVerified:
          map['isPhoneVerified'] == true || map['isEmailVerified'] == true,
      isActive: map['isActive'] != false,
      photoUrl: map['photoUrl']?.toString(),
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
    );
  }

  factory AppUserModel.fromJson(String source) {
    final decoded = jsonDecode(source) as Map<String, dynamic>;
    return AppUserModel.fromMap(decoded);
  }

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'uid': uid,
      'businessId': businessId,
      'fullName': fullName,
      'phone': phone,
      'email': email,
      'businessName': businessName,
      'role': role.value,
      'assignedPropertyIds': assignedPropertyIds,
      'isPhoneVerified': isPhoneVerified,
      'isActive': isActive,
      'photoUrl': photoUrl,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      'uid': uid,
      'businessId': businessId,
      'fullName': fullName,
      'phone': phone,
      'email': email,
      'businessName': businessName,
      'role': role.value,
      'assignedPropertyIds': assignedPropertyIds,
      'isPhoneVerified': isPhoneVerified,
      'isActive': isActive,
      'photoUrl': photoUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  String toJson() => jsonEncode(toCacheMap());

  static DateTime _parseDateTime(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    return DateTime.now();
  }
}
