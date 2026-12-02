import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pg_manager/core/constants/firestore_collections.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/data/models/app_user_model.dart';
import 'package:pg_manager/domain/entities/otp_session.dart';
import 'package:uuid/uuid.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final Uuid _uuid = const Uuid();

  Future<AppUserModel?> getCurrentUser() async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null) return null;

      final doc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(firebaseUser.uid)
          .get();

      if (!doc.exists || doc.data() == null) {
        throw const AuthException(
          'User profile record not found. Contact your business owner.',
          code: 'user-profile-missing',
        );
      }

      final model = AppUserModel.fromMap(doc.data()!);
      if (!model.isActive) {
        await _auth.signOut();
        throw const PermissionDeniedException(
          'Your account has been deactivated by the business owner.',
        );
      }

      return model;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } on FirebaseException catch (e) {
      throw DatabaseException(
        e.message ?? 'Unable to fetch user profile.',
        code: e.code,
      );
    }
  }

  Future<OtpSession> sendLoginOtp({required String phone}) async {
    final normalizedPhone = AppValidators.normalizeIndianMobile(phone);

    final query = await _firestore
        .collection(FirestoreCollections.users)
        .where('phone', isEqualTo: normalizedPhone)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw const AuthException(
        'No account found with this mobile number. Please create an account first.',
        code: 'user-not-found',
      );
    }

    final userData = query.docs.first.data();
    if (userData['isActive'] == false) {
      throw const PermissionDeniedException(
        'This staff account is currently inactive.',
      );
    }

    return _requestPhoneOtp(
      normalizedPhone: normalizedPhone,
      isRegistration: false,
    );
  }

  Future<OtpSession> sendRegistrationOtp({
    required String fullName,
    required String businessName,
    required String phone,
    String? email,
  }) async {
    final normalizedPhone = AppValidators.normalizeIndianMobile(phone);

    final existing = await _firestore
        .collection(FirestoreCollections.users)
        .where('phone', isEqualTo: normalizedPhone)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      throw const AuthException(
        'An account already exists with this mobile number.',
        code: 'phone-already-in-use',
      );
    }

    return _requestPhoneOtp(
      normalizedPhone: normalizedPhone,
      isRegistration: true,
      fullName: fullName.trim(),
      businessName: businessName.trim(),
      email: email?.trim().isEmpty == true ? null : email?.trim().toLowerCase(),
    );
  }

  Future<OtpSession> resendOtp(OtpSession session) {
    return _requestPhoneOtp(
      normalizedPhone: session.phone,
      isRegistration: session.isRegistration,
      resendToken: session.resendToken,
      fullName: session.fullName,
      businessName: session.businessName,
      email: session.email,
    );
  }

  Future<OtpSession> _requestPhoneOtp({
    required String normalizedPhone,
    required bool isRegistration,
    int? resendToken,
    String? fullName,
    String? businessName,
    String? email,
  }) async {
    final completer = Completer<OtpSession>();

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: normalizedPhone,
        forceResendingToken: resendToken,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          if (!completer.isCompleted) {
            completer.complete(
              OtpSession(
                phone: normalizedPhone,
                verificationId: credential.verificationId ?? '',
                isRegistration: isRegistration,
                resendToken: resendToken,
                fullName: fullName,
                businessName: businessName,
                email: email,
              ),
            );
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!completer.isCompleted) {
            completer.completeError(_mapFirebaseAuthException(e));
          }
        },
        codeSent: (String verificationId, int? token) {
          if (!completer.isCompleted) {
            completer.complete(
              OtpSession(
                phone: normalizedPhone,
                verificationId: verificationId,
                isRegistration: isRegistration,
                resendToken: token,
                fullName: fullName,
                businessName: businessName,
                email: email,
              ),
            );
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (!completer.isCompleted) {
            completer.complete(
              OtpSession(
                phone: normalizedPhone,
                verificationId: verificationId,
                isRegistration: isRegistration,
                resendToken: resendToken,
                fullName: fullName,
                businessName: businessName,
                email: email,
              ),
            );
          }
        },
      );

      return await completer.future;
    } on AppException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } on FirebaseException catch (e) {
      throw DatabaseException(
        e.message ?? 'Unable to send verification OTP.',
        code: e.code,
      );
    }
  }

  Future<AppUserModel> verifyOtp({
    required OtpSession session,
    required String otpCode,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: session.verificationId,
        smsCode: otpCode.trim(),
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw const AuthException('OTP verification failed. Please try again.');
      }

      if (session.isRegistration) {
        return _createOwnerWorkspace(
          uid: firebaseUser.uid,
          session: session,
        );
      }

      final doc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(firebaseUser.uid)
          .get();

      if (doc.exists && doc.data() != null) {
        final profile = AppUserModel.fromMap(doc.data()!);
        if (!profile.isActive) {
          await _auth.signOut();
          throw const PermissionDeniedException(
            'This staff account is currently inactive.',
          );
        }
        return profile;
      }

      // Fallback lookup by phone in case staff doc was pre-created before first login
      final byPhone = await _firestore
          .collection(FirestoreCollections.users)
          .where('phone', isEqualTo: session.phone)
          .limit(1)
          .get();

      if (byPhone.docs.isEmpty) {
        await _auth.signOut();
        throw const AuthException(
          'No business profile linked to this mobile number.',
          code: 'profile-not-found',
        );
      }

      final existingData = byPhone.docs.first.data();
      final migrated = AppUserModel.fromMap(<String, dynamic>{
        ...existingData,
        'uid': firebaseUser.uid,
        'isPhoneVerified': true,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      await _firestore
          .collection(FirestoreCollections.users)
          .doc(firebaseUser.uid)
          .set(migrated.toFirestoreMap());

      return migrated;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } on FirebaseException catch (e) {
      throw DatabaseException(
        e.message ?? 'Failed to complete OTP verification.',
        code: e.code,
      );
    }
  }

  Future<AppUserModel> _createOwnerWorkspace({
    required String uid,
    required OtpSession session,
  }) async {
    final now = DateTime.now();
    final businessId = 'biz_${_uuid.v4()}';
    final fullName = session.fullName ?? 'PG Owner';
    final businessName = session.businessName ?? 'My PG Business';

    final userModel = AppUserModel(
      uid: uid,
      businessId: businessId,
      fullName: fullName,
      phone: session.phone,
      email: session.email,
      businessName: businessName,
      role: UserRole.owner,
      isPhoneVerified: true,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    final batch = _firestore.batch();
    final businessRef =
        _firestore.collection(FirestoreCollections.businesses).doc(businessId);
    final userRef =
        _firestore.collection(FirestoreCollections.users).doc(uid);

    batch.set(businessRef, <String, dynamic>{
      'businessId': businessId,
      'businessName': businessName,
      'ownerUid': uid,
      'ownerName': fullName,
      'ownerPhone': session.phone,
      'ownerEmail': session.email,
      'plan': 'commercial',
      'isActive': true,
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });

    batch.set(userRef, userModel.toFirestoreMap());
    await batch.commit();
    await _auth.currentUser?.updateDisplayName(fullName);

    return userModel;
  }

  Future<AppUserModel> updateProfile({
    required AppUserModel currentUser,
    required String fullName,
    required String businessName,
    String? email,
  }) async {
    try {
      final now = DateTime.now();
      final cleanEmail =
          (email == null || email.trim().isEmpty) ? null : email.trim().toLowerCase();

      final updated = AppUserModel(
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
        updatedAt: now,
      );

      final batch = _firestore.batch();
      final userRef =
          _firestore.collection(FirestoreCollections.users).doc(currentUser.uid);

      batch.update(userRef, <String, dynamic>{
        'fullName': updated.fullName,
        'email': updated.email,
        'businessName': updated.businessName,
        'updatedAt': Timestamp.fromDate(now),
      });

      if (currentUser.role == UserRole.owner) {
        final businessRef = _firestore
            .collection(FirestoreCollections.businesses)
            .doc(currentUser.businessId);
        batch.update(businessRef, <String, dynamic>{
          'businessName': updated.businessName,
          'ownerName': updated.fullName,
          'ownerEmail': updated.email,
          'updatedAt': Timestamp.fromDate(now),
        });
      }

      await batch.commit();
      await _auth.currentUser?.updateDisplayName(updated.fullName);
      return updated;
    } on FirebaseException catch (e) {
      throw DatabaseException(
        e.message ?? 'Failed to update profile.',
        code: e.code,
      );
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  AuthException _mapFirebaseAuthException(FirebaseAuthException e) {
    final message = switch (e.code) {
      'invalid-phone-number' => 'Please enter a valid 10-digit mobile number.',
      'invalid-verification-code' => 'Invalid 6-digit OTP. Please check and try again.',
      'session-expired' => 'OTP expired. Tap Resend OTP to receive a new code.',
      'quota-exceeded' => 'SMS quota exceeded. Please try again later.',
      'too-many-requests' => 'Too many OTP requests. Please wait a moment.',
      'network-request-failed' => 'Network error. Check your internet connection.',
      _ => e.message ?? 'Phone authentication error occurred.',
    };
    return AuthException(message, code: e.code);
  }
}
