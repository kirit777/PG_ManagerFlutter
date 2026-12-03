import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/data/models/pg_complaint_model.dart';
import 'package:pg_manager/data/models/pg_tenant_model.dart';
import 'package:pg_manager/data/models/rent_record_model.dart';
import 'package:pg_manager/domain/entities/app_notification.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

typedef JsonMap = Map<String, dynamic>;

class NotificationReminderService {
  NotificationReminderService({
    required LocalStorageService localStorage,
    required HiveCacheService cacheService,
    required FirebaseBootstrapService firebaseBootstrap,
  })  : _localStorage = localStorage,
        _cacheService = cacheService,
        _firebaseBootstrap = firebaseBootstrap;

  final LocalStorageService _localStorage;
  final HiveCacheService _cacheService;
  final FirebaseBootstrapService _firebaseBootstrap;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _pluginInitialized = false;

  static const String _prefRentKey = 'rem_rent_enabled';
  static const String _prefComplaintKey = 'rem_complaint_enabled';
  static const String _prefExpiryKey = 'rem_expiry_enabled';
  static const String _prefDaysBeforeKey = 'rem_days_before';
  static String _readIdsKey(String businessId) => 'read_notif_ids_$businessId';

  ReminderPreferences loadPreferences() {
    final rawDays = _localStorage.getString(_prefDaysBeforeKey);
    final parsedDays = int.tryParse(rawDays ?? '') ?? 3;
    return ReminderPreferences(
      rentRemindersEnabled:
          _localStorage.getBool(_prefRentKey, defaultValue: true),
      complaintAlertsEnabled:
          _localStorage.getBool(_prefComplaintKey, defaultValue: true),
      agreementExpiryAlertsEnabled:
          _localStorage.getBool(_prefExpiryKey, defaultValue: true),
      daysBeforeDueReminder: parsedDays,
    );
  }

  Future<void> savePreferences(ReminderPreferences prefs) async {
    await _localStorage.setBool(_prefRentKey, prefs.rentRemindersEnabled);
    await _localStorage.setBool(
      _prefComplaintKey,
      prefs.complaintAlertsEnabled,
    );
    await _localStorage.setBool(
      _prefExpiryKey,
      prefs.agreementExpiryAlertsEnabled,
    );
    await _localStorage.setString(
      _prefDaysBeforeKey,
      prefs.daysBeforeDueReminder.toString(),
    );
  }

  Future<void> initializeChannels() async {
    if (_pluginInitialized || kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      await _localNotifications.initialize(initSettings);
      _pluginInitialized = true;

      if (_firebaseBootstrap.isConfigured) {
        await FirebaseMessaging.instance.requestPermission();
      }
    } catch (e) {
      AppLogger.warning('Local notifications initialization skipped: $e');
    }
  }

  Future<void> triggerImmediateReminder({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    await initializeChannels();
    if (!_pluginInitialized) return;

    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'pg_manager_reminders',
          'PG Manager Reminders',
          channelDescription: 'Rent due, maintenance, and agreement alerts',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _localNotifications.show(id, title, body, details);
    } catch (e) {
      AppLogger.warning('Unable to display local notification: $e');
    }
  }

  Future<List<AppNotificationItem>> buildOperationalAlerts({
    required AppUser user,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final prefs = loadPreferences();
    final readIds = _readStringList(box.get(_readIdsKey(user.businessId))).toSet();
    final now = DateTime.now();

    final alerts = <AppNotificationItem>[];

    // 1. Rent Due & Overdue Alerts
    if (prefs.rentRemindersEnabled) {
      final rents = _readMapList(box.get('rent_records_${user.businessId}'))
          .map((m) => RentRecordModel.fromMap(m))
          .where((r) => user.canAccessProperty(r.propertyId) && r.dueAmount > 0);

      for (final rent in rents) {
        final daysUntilDue = rent.dueDate.difference(now).inDays;
        if (daysUntilDue <= prefs.daysBeforeDueReminder) {
          final id = 'notif_rent_${rent.id}';
          final isOverdue = now.isAfter(rent.dueDate);
          alerts.add(
            AppNotificationItem(
              id: id,
              businessId: user.businessId,
              propertyId: rent.propertyId,
              type: NotificationAlertType.rentDue,
              title: isOverdue
                  ? 'Overdue Rent • ${rent.tenantName}'
                  : 'Upcoming Rent Due • ${rent.tenantName}',
              body:
                  '${rent.propertyName} (${rent.roomBedLabel}) • Balance ${AppFormatters.currency(rent.dueAmount)} due ${AppFormatters.date(rent.dueDate)}.',
              targetRoute: AppRoutes.finance,
              isRead: readIds.contains(id),
              createdAt: rent.updatedAt,
            ),
          );
        }
      }
    }

    // 2. Active High/Urgent Service Complaints
    if (prefs.complaintAlertsEnabled) {
      final complaints = _readMapList(box.get('complaints_${user.businessId}'))
          .map((m) => PgComplaintModel.fromMap(m))
          .where(
            (c) =>
                user.canAccessProperty(c.propertyId) && c.status.isActiveTicket,
          );

      for (final cmp in complaints) {
        final id = 'notif_cmp_${cmp.id}';
        alerts.add(
          AppNotificationItem(
            id: id,
            businessId: user.businessId,
            propertyId: cmp.propertyId,
            type: NotificationAlertType.complaintUpdate,
            title: '${cmp.priority.label} Priority: ${cmp.title}',
            body: '${cmp.locationSubtitle} • Status: ${cmp.status.label}',
            targetRoute: AppRoutes.serviceDetailPath(cmp.id),
            isRead: readIds.contains(id),
            createdAt: cmp.updatedAt,
          ),
        );
      }
    }

    // 3. Tenant Agreement Expiry Alerts (within 30 days)
    if (prefs.agreementExpiryAlertsEnabled) {
      final tenants = _readMapList(box.get('tenants_${user.businessId}'))
          .map((m) => PgTenantModel.fromMap(m))
          .where(
            (t) =>
                user.canAccessProperty(t.propertyId) &&
                t.status == TenantStatus.active &&
                t.expectedLeavingDate != null,
          );

      for (final tenant in tenants) {
        final expiry = tenant.expectedLeavingDate!;
        final daysLeft = expiry.difference(now).inDays;
        if (daysLeft <= 30) {
          final id = 'notif_exp_${tenant.id}';
          alerts.add(
            AppNotificationItem(
              id: id,
              businessId: user.businessId,
              propertyId: tenant.propertyId,
              type: NotificationAlertType.agreementExpiry,
              title: 'Agreement Ending Soon • ${tenant.fullName}',
              body:
                  '${tenant.propertyName} (${tenant.roomBedLabel}) • Expected checkout ${AppFormatters.date(expiry)}.',
              targetRoute: AppRoutes.tenantDetailPath(tenant.id),
              isRead: readIds.contains(id),
              createdAt: tenant.updatedAt,
            ),
          );
        }
      }
    }

    alerts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return alerts;
  }

  Future<void> markAllAsRead({
    required AppUser user,
    required List<AppNotificationItem> items,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final existing =
        _readStringList(box.get(_readIdsKey(user.businessId))).toSet();
    for (final item in items) {
      existing.add(item.id);
    }
    await box.put(_readIdsKey(user.businessId), jsonEncode(existing.toList()));
  }

  List<JsonMap> _readMapList(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<JsonMap>().toList();
      }
    }
    return <JsonMap>[];
  }

  List<String> _readStringList(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    }
    return <String>[];
  }
}
