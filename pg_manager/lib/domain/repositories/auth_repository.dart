import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/otp_session.dart';

abstract interface class AuthRepository {
  Future<Result<AppUser?>> getCurrentUser();

  Future<Result<OtpSession>> sendLoginOtp({
    required String phone,
  });

  Future<Result<OtpSession>> sendRegistrationOtp({
    required String fullName,
    required String businessName,
    required String phone,
    String? email,
  });

  Future<Result<OtpSession>> resendOtp(OtpSession session);

  Future<Result<AppUser>> verifyOtp({
    required OtpSession session,
    required String otpCode,
  });

  Future<Result<AppUser>> updateProfile({
    required String fullName,
    required String businessName,
    String? email,
  });

  Future<Result<void>> logout();
}
