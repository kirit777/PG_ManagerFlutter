import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/app_notification.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/notifications/providers/notification_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final alertsAsync = ref.watch(operationalNotificationsProvider);
    final items = alertsAsync.valueOrNull ?? const <AppNotificationItem>[];
    final hasUnread = items.any((i) => !i.isRead);

    return Scaffold(
      appBar: PgAppBar(
        title: context.tr('notifications_alerts'),
        actions: [
          if (hasUnread && user != null)
            TextButton(
              onPressed: () async {
                await ref
                    .read(notificationReminderServiceProvider)
                    .markAllAsRead(user: user, items: items);
                ref.invalidate(operationalNotificationsProvider);
              },
              child: const Text('Mark All Read'),
            ),
        ],
      ),
      body: SafeArea(
        child: alertsAsync.when(
          loading: () =>
              const PgLoadingState(message: 'Checking rent & service alerts...'),
          error: (e, _) => PgErrorState(message: e.toString()),
          data: (notifications) {
            if (notifications.isEmpty) {
              return const PgEmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'All Caught Up',
                message:
                    'No overdue rent, urgent maintenance complaints, or expiring agreements right now.',
              );
            }

            return ListView.separated(
              padding: AppSpacing.screenPadding,
              itemCount: notifications.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final item = notifications[index];
                final (IconData icon, Color bg, Color fg) = switch (item.type) {
                  NotificationAlertType.rentDue => (
                      Icons.currency_rupee_rounded,
                      colors.errorSoft,
                      colors.error,
                    ),
                  NotificationAlertType.complaintUpdate => (
                      Icons.build_circle_outlined,
                      colors.warningSoft,
                      colors.warning,
                    ),
                  NotificationAlertType.agreementExpiry => (
                      Icons.event_busy_outlined,
                      colors.softPurple,
                      colors.primary,
                    ),
                  NotificationAlertType.systemNotice => (
                      Icons.campaign_outlined,
                      colors.softPurple,
                      colors.primary,
                    ),
                };

                return PgCard(
                  onTap: item.targetRoute != null
                      ? () => context.push(item.targetRoute!)
                      : null,
                  borderColor: item.isRead ? colors.border : colors.primary,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: Icon(icon, color: fg, size: 20),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (!item.isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: colors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.body,
                              style: textTheme.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppFormatters.relativeDateTime(item.createdAt),
                              style: textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
