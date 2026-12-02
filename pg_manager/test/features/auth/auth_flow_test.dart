import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/data/datasources/auth_local_datasource.dart';
import 'package:pg_manager/data/repositories/auth_repository_impl.dart';
import 'package:pg_manager/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_phone_test_');
    cacheService = HiveCacheService();
    await cacheService.initialize(testPath: tempDir.path);
  });

  tearDown(() async {
    await cacheService.clearAllCaches();
  });

  tearDownAll(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('AuthRepositoryImpl (Mobile OTP Persistence)', () {
    test('registers owner via mobile OTP, updates profile, logs out, and logs back in',
        () async {
      final localDataSource = AuthLocalDataSource(cacheService);
      final repository = AuthRepositoryImpl(
        firebaseBootstrap: FirebaseBootstrapService(),
        localDataSource: localDataSource,
      );

      final regOtpResult = await repository.sendRegistrationOtp(
        fullName: 'Rahul Sharma',
        businessName: 'Green Valley PG',
        phone: '9876543210',
        email: 'rahul@greenvalley.com',
      );

      expect(regOtpResult.isSuccess, isTrue);
      final regSession = regOtpResult.valueOrNull!;
      expect(regSession.phone, '+919876543210');

      final verifyRegResult = await repository.verifyOtp(
        session: regSession,
        otpCode: '123456',
      );

      expect(verifyRegResult.isSuccess, isTrue);
      final user = verifyRegResult.valueOrNull!;
      expect(user.role, UserRole.owner);
      expect(user.businessId, startsWith('biz_'));
      expect(user.phone, '+919876543210');
      expect(user.isPhoneVerified, isTrue);

      final updateResult = await repository.updateProfile(
        fullName: 'Rahul K. Sharma',
        businessName: 'Green Valley Hostels',
        email: 'rahul@greenvalley.com',
      );
      expect(updateResult.valueOrNull?.fullName, 'Rahul K. Sharma');
      expect(updateResult.valueOrNull?.businessName, 'Green Valley Hostels');

      await repository.logout();
      final currentAfterLogout = await repository.getCurrentUser();
      expect(currentAfterLogout.valueOrNull, isNull);

      final loginOtpResult = await repository.sendLoginOtp(phone: '9876543210');
      expect(loginOtpResult.isSuccess, isTrue);

      final loginVerifyResult = await repository.verifyOtp(
        session: loginOtpResult.valueOrNull!,
        otpCode: '123456',
      );
      expect(loginVerifyResult.isSuccess, isTrue);
      expect(loginVerifyResult.valueOrNull?.businessName, 'Green Valley Hostels');
    });
  });

  group('Phase 03 Mobile Auth UI Flow', () {
    testWidgets('navigates from Splash to Onboarding to Mobile Login',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localStorageServiceProvider.overrideWithValue(
              LocalStorageService(prefs),
            ),
            hiveCacheServiceProvider.overrideWithValue(cacheService),
            firebaseBootstrapServiceProvider.overrideWithValue(
              FirebaseBootstrapService(),
            ),
          ],
          child: const PgManagerApp(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Skip'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Send OTP'), findsOneWidget);
    });
  });
}
