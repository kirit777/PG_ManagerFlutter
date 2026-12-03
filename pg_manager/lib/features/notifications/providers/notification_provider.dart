import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/domain/entities/app_notification.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/notifications/services/notification_reminder_service.dart';

final notificationReminderServiceProvider =
    Provider<NotificationReminderService>((ref) {
  return NotificationReminderService(
    localStorage: ref.watch(localStorageServiceProvider),
    cacheService: ref.watch(hiveCacheServiceProvider),
    firebaseBootstrap: ref.watch(firebaseBootstrapServiceProvider),
  );
});

final reminderPreferencesProvider =
    NotifierProvider<ReminderPreferencesNotifier, ReminderPreferences>(
  ReminderPreferencesNotifier.new,
);

class ReminderPreferencesNotifier extends Notifier<ReminderPreferences> {
  @override
  ReminderPreferences build() {
    final service = ref.watch(notificationReminderServiceProvider);
    return service.loadPreferences();
  }

  Future<void> updatePreferences(ReminderPreferences updated) async {
    state = updated;
    final service = ref.read(notificationReminderServiceProvider);
    await service.savePreferences(updated);
    ref.invalidate(operationalNotificationsProvider);
  }
}

final operationalNotificationsProvider =
    FutureProvider<List<AppNotificationItem>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <AppNotificationItem>[];

  ref.watch(reminderPreferencesProvider);
  final service = ref.watch(notificationReminderServiceProvider);
  return service.buildOperationalAlerts(user: user);
});

final unreadNotificationCountProvider = Provider<int>((ref) {
  final items =
      ref.watch(operationalNotificationsProvider).valueOrNull ?? const [];
  return items.where((item) => !item.isRead).length;
});
