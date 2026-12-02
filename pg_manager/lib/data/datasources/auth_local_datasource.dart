import 'dart:convert';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/data/models/app_user_model.dart';
import 'package:pg_manager/domain/entities/otp_session.dart';
import 'package:uuid/uuid.dart';

class AuthLocalDataSource {
  AuthLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;
  final Uuid _uuid = const Uuid();

  static const String _activeSessionKey = 'active_session_user';
  static const String _localAccountsKey = 'local_phone_accounts';
  static const String localDevOtpCode = '123456';

  Future<AppUserModel?> getCachedSession() async {
    if (!_cacheService.isInitialized) return null;
    final box = _cacheService.box(StorageKeys.userSessionBox);
    final raw = box.get(_activeSessionKey);
    if (raw is String && raw.isNotEmpty) {
      return AppUserModel.fromJson(raw);
    }
    return null;
  }

  Future<void> cacheSession(AppUserModel user) async {
    if (!_cacheService.isInitialized) return;
    final box = _cacheService.box(StorageKeys.userSessionBox);
    await box.put(_activeSessionKey, user.toJson());
  }

  Future<void> clearSession() async {
    if (!_cacheService.isInitialized) return;
    final box = _cacheService.box(StorageKeys.userSessionBox);
    await box.delete(_activeSessionKey);
  }

  Future<OtpSession> sendLocalLoginOtp({required String phone}) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.userSessionBox);
    final accounts = _readAccountsMap(box.get(_localAccountsKey));
    final normalizedPhone = AppValidators.normalizeIndianMobile(phone);

    if (!accounts.containsKey(normalizedPhone)) {
      throw const AuthException(
        'No account found with this mobile number. Please create an account first.',
        code: 'user-not-found',
      );
    }

    return OtpSession(
      phone: normalizedPhone,
      verificationId: 'local_ver_${_uuid.v4()}',
      isRegistration: false,
      devOtpHint: localDevOtpCode,
    );
  }

  Future<OtpSession> sendLocalRegistrationOtp({
    required String fullName,
    required String businessName,
    required String phone,
    String? email,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.userSessionBox);
    final accounts = _readAccountsMap(box.get(_localAccountsKey));
    final normalizedPhone = AppValidators.normalizeIndianMobile(phone);

    if (accounts.containsKey(normalizedPhone)) {
      throw const AuthException(
        'An account already exists with this mobile number.',
        code: 'phone-already-in-use',
      );
    }

    return OtpSession(
      phone: normalizedPhone,
      verificationId: 'local_ver_${_uuid.v4()}',
      isRegistration: true,
      fullName: fullName.trim(),
      businessName: businessName.trim(),
      email: (email == null || email.trim().isEmpty)
          ? null
          : email.trim().toLowerCase(),
      devOtpHint: localDevOtpCode,
    );
  }

  Future<AppUserModel> verifyLocalOtp({
    required OtpSession session,
    required String otpCode,
  }) async {
    await _cacheService.initialize();
    if (otpCode.trim() != localDevOtpCode) {
      throw const AuthException(
        'Invalid OTP code. Please enter the 6-digit OTP.',
        code: 'invalid-verification-code',
      );
    }

    final box = _cacheService.box(StorageKeys.userSessionBox);
    final accounts = _readAccountsMap(box.get(_localAccountsKey));

    if (session.isRegistration) {
      final now = DateTime.now();
      final user = AppUserModel(
        uid: 'usr_${_uuid.v4()}',
        businessId: 'biz_${_uuid.v4()}',
        fullName: session.fullName ?? 'PG Owner',
        phone: session.phone,
        email: session.email,
        businessName: session.businessName ?? 'My PG Business',
        role: UserRole.owner,
        isPhoneVerified: true,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );

      accounts[session.phone] = user.toCacheMap();
      await box.put(_localAccountsKey, jsonEncode(accounts));
      await cacheSession(user);
      return user;
    }

    final record = accounts[session.phone];
    if (record is! Map<String, dynamic>) {
      throw const AuthException(
        'Account record not found. Please register again.',
        code: 'user-not-found',
      );
    }

    final user = AppUserModel.fromMap(record);
    await cacheSession(user);
    return user;
  }

  Future<AppUserModel> updateLocalProfile({
    required AppUserModel currentUser,
    required String fullName,
    required String businessName,
    String? email,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.userSessionBox);
    final accounts = _readAccountsMap(box.get(_localAccountsKey));
    final cleanEmail = (email == null || email.trim().isEmpty)
        ? null
        : email.trim().toLowerCase();

    final updatedUser = AppUserModel(
      uid: currentUser.uid,
      businessId: currentUser.businessId,
      fullName: fullName.trim(),
      phone: currentUser.phone,
      email: cleanEmail,
      businessName: businessName.trim(),
      role: currentUser.role,
      assignedPropertyIds: currentUser.assignedPropertyIds,
      isPhoneVerified: currentUser.isPhoneVerified,
      isActive: currentUser.isActive,
      photoUrl: currentUser.photoUrl,
      createdAt: currentUser.createdAt,
      updatedAt: DateTime.now(),
    );

    accounts[updatedUser.phone] = updatedUser.toCacheMap();
    await box.put(_localAccountsKey, jsonEncode(accounts));
    await cacheSession(updatedUser);
    return updatedUser;
  }

  Map<String, dynamic> _readAccountsMap(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    }
    return <String, dynamic>{};
  }
}
