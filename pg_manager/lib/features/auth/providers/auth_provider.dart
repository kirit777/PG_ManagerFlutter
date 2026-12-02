import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/data/datasources/auth_local_datasource.dart';
import 'package:pg_manager/data/repositories/auth_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/otp_session.dart';
import 'package:pg_manager/domain/repositories/auth_repository.dart';

final authLocalDataSourceProvider = Provider<AuthLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return AuthLocalDataSource(cacheService);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final firebaseBootstrap = ref.watch(firebaseBootstrapServiceProvider);
  final localDataSource = ref.watch(authLocalDataSourceProvider);
  return AuthRepositoryImpl(
    firebaseBootstrap: firebaseBootstrap,
    localDataSource: localDataSource,
  );
});

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
  OnboardingCompletedNotifier.new,
);

class OnboardingCompletedNotifier extends Notifier<bool> {
  @override
  bool build() {
    final storage = ref.watch(localStorageServiceProvider);
    return storage.getBool(StorageKeys.onboardingCompleted, defaultValue: false);
  }

  Future<void> completeOnboarding() async {
    state = true;
    final storage = ref.read(localStorageServiceProvider);
    await storage.setBool(StorageKeys.onboardingCompleted, true);
  }
}

final pendingOtpSessionProvider = StateProvider<OtpSession?>((ref) => null);

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);

class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final repository = ref.watch(authRepositoryProvider);
    final result = await repository.getCurrentUser();
    return result.when(
      success: (user) => user,
      failure: (_) => null,
    );
  }

  Future<Failure?> requestLoginOtp({required String phone}) async {
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.sendLoginOtp(phone: phone);
    return result.when(
      success: (session) {
        ref.read(pendingOtpSessionProvider.notifier).state = session;
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> requestRegistrationOtp({
    required String fullName,
    required String businessName,
    required String phone,
    String? email,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.sendRegistrationOtp(
      fullName: fullName,
      businessName: businessName,
      phone: phone,
      email: email,
    );
    return result.when(
      success: (session) {
        ref.read(pendingOtpSessionProvider.notifier).state = session;
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> resendOtp() async {
    final currentSession = ref.read(pendingOtpSessionProvider);
    if (currentSession == null) {
      return const AuthFailure(message: 'OTP session expired. Please try again.');
    }

    final repository = ref.read(authRepositoryProvider);
    final result = await repository.resendOtp(currentSession);
    return result.when(
      success: (updatedSession) {
        ref.read(pendingOtpSessionProvider.notifier).state = updatedSession;
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> verifyOtp(String otpCode) async {
    final currentSession = ref.read(pendingOtpSessionProvider);
    if (currentSession == null) {
      return const AuthFailure(message: 'OTP session expired. Please request again.');
    }

    final repository = ref.read(authRepositoryProvider);
    final result = await repository.verifyOtp(
      session: currentSession,
      otpCode: otpCode,
    );

    return result.when(
      success: (user) {
        ref.read(pendingOtpSessionProvider.notifier).state = null;
        state = AsyncData<AppUser?>(user);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  void clearPendingOtpSession() {
    ref.read(pendingOtpSessionProvider.notifier).state = null;
  }

  Future<Failure?> updateProfile({
    required String fullName,
    required String businessName,
    String? email,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.updateProfile(
      fullName: fullName,
      businessName: businessName,
      email: email,
    );
    return result.when(
      success: (updated) {
        state = AsyncData<AppUser?>(updated);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<void> logout() async {
    final repository = ref.read(authRepositoryProvider);
    await repository.logout();
    ref.read(pendingOtpSessionProvider.notifier).state = null;
    state = const AsyncData<AppUser?>(null);
  }
}

final currentUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authControllerProvider).valueOrNull;
});

final hasPermissionProvider =
    Provider.family<bool, AppPermission>((ref, permission) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return false;
  return user.hasPermission(permission);
});
