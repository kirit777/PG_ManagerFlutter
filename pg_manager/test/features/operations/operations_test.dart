import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/theme/app_theme.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/operations_local_datasource.dart';
import 'package:pg_manager/data/repositories/operations_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_notice.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_visitor.dart';
import 'package:pg_manager/domain/repositories/operations_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/notices/providers/notice_provider.dart';
import 'package:pg_manager/features/notices/screens/notices_screen.dart';
import 'package:pg_manager/features/settings/services/business_backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_ops_test_');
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

  group('OperationsRepositoryImpl & BusinessBackupService', () {
    test('publishes notices, logs visitor check-in/out, and exports JSON backup',
        () async {
      final now = DateTime.now();
      final owner = AppUser(
        uid: 'usr_owner',
        businessId: 'biz_1',
        fullName: 'Rahul Sharma',
        phone: '+919876543210',
        businessName: 'Green Valley Group',
        role: UserRole.owner,
        isPhoneVerified: true,
        createdAt: now,
        updatedAt: now,
      );

      final repo = OperationsRepositoryImpl(
        localDataSource: OperationsLocalDataSource(cacheService),
      );

      // 1. Publish Notice
      final noticeRes = await repo.saveNotice(
        user: owner,
        notice: PgNotice(
          id: '',
          businessId: 'biz_1',
          title: 'Water Tank Maintenance',
          message: 'Water supply paused 10 AM - 12 PM tomorrow.',
          category: NoticeCategory.maintenance,
          isPinned: true,
          publishedBy: owner.fullName,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(noticeRes.isSuccess, isTrue);

      // 2. Log Visitor Entry & Check-Out
      final visRes = await repo.logVisitorEntry(
        user: owner,
        visitor: PgVisitor(
          id: '',
          businessId: 'biz_1',
          propertyId: 'prop_1',
          propertyName: 'Green Valley PG',
          visitorName: 'Vikram Singh',
          visitorPhone: '9876543210',
          purpose: VisitorPurpose.family,
          roomNumber: '101',
          checkInTime: now,
          loggedBy: owner.fullName,
          createdAt: now,
          updatedAt: now,
        ),
      );
      final visitor = visRes.valueOrNull!;
      expect(visitor.isInside, isTrue);

      final outRes = await repo.markVisitorCheckOut(
        user: owner,
        visitorId: visitor.id,
      );
      expect(outRes.valueOrNull?.isInside, isFalse);

      // 3. Export JSON Backup
      final backupJson = await BusinessBackupService.buildBackupJson(
        cacheService: cacheService,
        user: owner,
      );
      expect(backupJson, contains('Water Tank Maintenance'));
      expect(backupJson, contains('Vikram Singh'));
    });
  });

  group('Phase 13 NoticesScreen UI', () {
    testWidgets('renders NoticesScreen and pinned announcement', (tester) async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final owner = AppUser(
        uid: 'usr_1',
        businessId: 'biz_1',
        fullName: 'Rahul Sharma',
        phone: '+919876543210',
        businessName: 'Green Valley Group',
        role: UserRole.owner,
        isPhoneVerified: true,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localStorageServiceProvider.overrideWithValue(
              LocalStorageService(prefs),
            ),
            currentUserProvider.overrideWithValue(owner),
            accessiblePropertiesProvider.overrideWith(
              (ref) async => const <PgProperty>[],
            ),
            operationsRepositoryProvider.overrideWithValue(
              _FakeOperationsRepository(now),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const NoticesScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Notices & Announcements'), findsOneWidget);
      expect(find.text('Water Tank Maintenance'), findsOneWidget);
      expect(find.text('+ Publish Notice'), findsOneWidget);
    });
  });
}

class _FakeOperationsRepository implements OperationsRepository {
  _FakeOperationsRepository(this._now);

  final DateTime _now;

  @override
  Future<Result<void>> deleteNotice({
    required AppUser user,
    required String noticeId,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<List<PgNotice>>> getNotices({
    required AppUser user,
    String? propertyId,
  }) async {
    return Success<List<PgNotice>>([
      PgNotice(
        id: 'n1',
        businessId: user.businessId,
        title: 'Water Tank Maintenance',
        message: 'Scheduled cleaning on Sunday morning.',
        category: NoticeCategory.maintenance,
        isPinned: true,
        publishedBy: user.fullName,
        createdAt: _now,
        updatedAt: _now,
      ),
    ]);
  }

  @override
  Future<Result<List<PgVisitor>>> getVisitors({
    required AppUser user,
    String? propertyId,
  }) async =>
      const Success<List<PgVisitor>>(<PgVisitor>[]);

  @override
  Future<Result<PgVisitor>> logVisitorEntry({
    required AppUser user,
    required PgVisitor visitor,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<PgVisitor>> markVisitorCheckOut({
    required AppUser user,
    required String visitorId,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<PgNotice>> saveNotice({
    required AppUser user,
    required PgNotice notice,
  }) async =>
      Success<PgNotice>(notice);
}
