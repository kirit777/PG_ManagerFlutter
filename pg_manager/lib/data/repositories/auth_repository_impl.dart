import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/auth_local_datasource.dart';
import 'package:pg_manager/data/datasources/auth_remote_datasource.dart';
import 'package:pg_manager/data/models/app_user_model.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/otp_session.dart';
import 'package:pg_manager/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required FirebaseBootstrapService firebaseBootstrap,
    required AuthLocalDataSource localDataSource,
    AuthRemoteDataSource? remoteDataSource,
  })  : _firebaseBootstrap = firebaseBootstrap,
        _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final FirebaseBootstrapService _firebaseBootstrap;
  final AuthLocalDataSource _localDataSource;
  final AuthRemoteDataSource? _remoteDataSource;

  AuthRemoteDataSource get _remote =>
      _remoteDataSource ?? AuthRemoteDataSource();

  @override
  Future<Result<AppUser?>> getCurrentUser() async {
    try {
      if (_firebaseBootstrap.isConfigured) {
        try {
          final remoteUser = await _remote.getCurrentUser();
          if (remoteUser != null) {
            await _localDataSource.cacheSession(remoteUser);
            return Success<AppUser?>(remoteUser);
          }
          await _localDataSource.clearSession();
          return const Success<AppUser?>(null);
        } on NetworkException {
          final cached = await _localDataSource.getCachedSession();
          return Success<AppUser?>(cached);
        }
      }

      final cachedUser = await _localDataSource.getCachedSession();
      return Success<AppUser?>(cachedUser);
    } on AppException catch (e) {
      return Err<AppUser?>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Unexpected error restoring session', error: e, stackTrace: st);
      return const Err<AppUser?>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<OtpSession>> sendLoginOtp({required String phone}) async {
    try {
      final OtpSession session;
      if (_firebaseBootstrap.isConfigured) {
        session = await _remote.sendLoginOtp(phone: phone);
      } else {
        session = await _localDataSource.sendLocalLoginOtp(phone: phone);
      }
      return Success<OtpSession>(session);
    } on AppException catch (e) {
      return Err<OtpSession>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Unexpected error sending login OTP', error: e, stackTrace: st);
      return const Err<OtpSession>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<OtpSession>> sendRegistrationOtp({
    required String fullName,
    required String businessName,
    required String phone,
    String? email,
  }) async {
    try {
      final OtpSession session;
      if (_firebaseBootstrap.isConfigured) {
        session = await _remote.sendRegistrationOtp(
          fullName: fullName,
          businessName: businessName,
          phone: phone,
          email: email,
        );
      } else {
        session = await _localDataSource.sendLocalRegistrationOtp(
          fullName: fullName,
          businessName: businessName,
          phone: phone,
          email: email,
        );
      }
      return Success<OtpSession>(session);
    } on AppException catch (e) {
      return Err<OtpSession>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Unexpected error sending registration OTP', error: e, stackTrace: st);
      return const Err<OtpSession>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<OtpSession>> resendOtp(OtpSession session) async {
    try {
      if (_firebaseBootstrap.isConfigured) {
        final refreshed = await _remote.resendOtp(session);
        return Success<OtpSession>(refreshed);
      }
      return Success<OtpSession>(session);
    } on AppException catch (e) {
      return Err<OtpSession>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Unexpected error resending OTP', error: e, stackTrace: st);
      return const Err<OtpSession>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<AppUser>> verifyOtp({
    required OtpSession session,
    required String otpCode,
  }) async {
    try {
      final AppUserModel user;
      if (_firebaseBootstrap.isConfigured) {
        user = await _remote.verifyOtp(session: session, otpCode: otpCode);
        await _localDataSource.cacheSession(user);
      } else {
        user = await _localDataSource.verifyLocalOtp(
          session: session,
          otpCode: otpCode,
        );
      }
      return Success<AppUser>(user);
    } on AppException catch (e) {
      return Err<AppUser>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Unexpected error verifying OTP', error: e, stackTrace: st);
      return const Err<AppUser>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<AppUser>> updateProfile({
    required String fullName,
    required String businessName,
    String? email,
  }) async {
    try {
      final cached = await _localDataSource.getCachedSession();
      if (cached == null) {
        return const Err<AppUser>(
          AuthFailure(message: 'No active session found.'),
        );
      }

      final AppUserModel updated;
      if (_firebaseBootstrap.isConfigured) {
        updated = await _remote.updateProfile(
          currentUser: cached,
          fullName: fullName,
          businessName: businessName,
          email: email,
        );
        await _localDataSource.cacheSession(updated);
      } else {
        updated = await _localDataSource.updateLocalProfile(
          currentUser: cached,
          fullName: fullName,
          businessName: businessName,
          email: email,
        );
      }
      return Success<AppUser>(updated);
    } on AppException catch (e) {
      return Err<AppUser>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Unexpected profile update error', error: e, stackTrace: st);
      return const Err<AppUser>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      if (_firebaseBootstrap.isConfigured) {
        await _remote.logout();
      }
      await _localDataSource.clearSession();
      return const Success<void>(null);
    } on AppException catch (e) {
      return Err<void>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Unexpected logout error', error: e, stackTrace: st);
      return const Err<void>(UnexpectedFailure());
    }
  }

  Failure _mapException(AppException exception) {
    return switch (exception) {
      AuthException(:final message, :final code) =>
        AuthFailure(message: message, code: code),
      NetworkException(:final message, :final code) =>
        NetworkFailure(message: message, code: code),
      DatabaseException(:final message, :final code) =>
        DatabaseFailure(message: message, code: code),
      StorageException(:final message, :final code) =>
        StorageFailure(message: message, code: code),
      PermissionDeniedException(:final message, :final code) =>
        PermissionFailure(message: message, code: code),
      ValidationException(:final message, :final code) =>
        ValidationFailure(message: message, code: code),
      CacheException(:final message, :final code) =>
        CacheFailure(message: message, code: code),
    };
  }
}
