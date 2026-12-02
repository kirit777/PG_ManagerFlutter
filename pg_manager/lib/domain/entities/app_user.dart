import 'package:equatable/equatable.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';

class AppUser extends Equatable {
  const AppUser({
    required this.uid,
    required this.businessId,
    required this.fullName,
    required this.phone,
    required this.businessName,
    required this.role,
    required this.isPhoneVerified,
    required this.createdAt,
    required this.updatedAt,
    this.email,
    this.assignedPropertyIds = const <String>[],
    this.isActive = true,
    this.photoUrl,
  });

  final String uid;
  final String businessId;
  final String fullName;
  final String phone;
  final String? email;
  final String businessName;
  final UserRole role;
  final List<String> assignedPropertyIds;
  final bool isPhoneVerified;
  final bool isActive;
  final String? photoUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool hasPermission(AppPermission permission) {
    return RolePermissions.hasPermission(role, permission);
  }

  bool canAccessProperty(String propertyId) {
    if (role == UserRole.owner) return true;
    return assignedPropertyIds.contains(propertyId);
  }

  AppUser copyWith({
    String? uid,
    String? businessId,
    String? fullName,
    String? phone,
    String? email,
    String? businessName,
    UserRole? role,
    List<String>? assignedPropertyIds,
    bool? isPhoneVerified,
    bool? isActive,
    String? photoUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      businessId: businessId ?? this.businessId,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      businessName: businessName ?? this.businessName,
      role: role ?? this.role,
      assignedPropertyIds: assignedPropertyIds ?? this.assignedPropertyIds,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      isActive: isActive ?? this.isActive,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        uid,
        businessId,
        fullName,
        phone,
        email,
        businessName,
        role,
        assignedPropertyIds,
        isPhoneVerified,
        isActive,
        photoUrl,
        createdAt,
        updatedAt,
      ];
}
