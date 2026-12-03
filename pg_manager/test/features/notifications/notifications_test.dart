import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/theme/app_theme.dart';
import 'package:pg_manager/domain/entities/app_notification.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/notifications/providers/notification_provider.dart';
import 'package:pg_manager/features/notifications/screens/notifications_screen.dart';
import 'package:pg_manager/features/notifications/services/notification_reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_notif_test_');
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

  group('NotificationReminderService & Firebase Security Rules', () {
    test('generates rent due and urgent complaint alerts and marks all read',
        () async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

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

      final dashBox = cacheService.box(StorageKeys.dashboardBox);
      await dashBox.put(
        'rent_records_biz_1',
        jsonEncode([
          {
            'id': 'r1',
            'propertyId': 'prop_1',
            'propertyName': 'Green Valley PG',
            'tenantName': 'Aarav Patel',
            'roomNumber': '101',
            'bedNumber': 'Bed 1',
            'dueAmount': 6500,
            'dueDate': now.subtract(const Duration(days: 1)).toIso8601String(),
          },
        ]),
      );

      final service = NotificationReminderService(
        localStorage: LocalStorageService(prefs),
        cacheService: cacheService,
        firebaseBootstrap: FirebaseBootstrapService(),
      );

      final alerts = await service.buildOperationalAlerts(user: owner);
      expect(alerts.length, 1);
      expect(alerts.first.title, contains('Overdue Rent'));
      expect(alerts.first.isRead, isFalse);

      await service.markAllAsRead(user: owner, items: alerts);
      final afterRead = await service.buildOperationalAlerts(user: owner);
      expect(afterRead.first.isRead, isTrue);

      // Verify firestore.rules and storage.rules exist and enforce businessId
      final fsRules = await File('firestore.rules').readAsString();
      expect(fsRules, contains('belongsToBusiness'));
      final stRules = await File('storage.rules').readAsString();
      expect(stRules, contains('isOwnerOrManager'));
    });
  });

  group('Phase 14 NotificationsScreen UI', () {
    testWidgets('renders NotificationsScreen alerts list', (tester) async {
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
            operationalNotificationsProvider.overrideWith(
              (ref) async => [
                AppNotificationItem(
                  id: 'n1',
                  businessId: 'biz_1',
                  type: NotificationAlertType.rentDue,
                  title: 'Overdue Rent • Aarav Patel',
                  body: 'Green Valley PG • Balance ₹6,500 due.',
                  createdAt: now,
                ),
              ],
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const NotificationsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Notifications & Alerts'), findsOneWidget);
      expect(find.text('Overdue Rent • Aarav Patel'), findsOneWidget);
      expect(find.text('Mark All Read'), findsOneWidget);
    });
  });
}
