import 'package:equatable/equatable.dart';

enum NotificationAlertType {
  rentDue('rent_due', 'Rent Due Reminder'),
  complaintUpdate('complaint_update', 'Service & Complaint'),
  agreementExpiry('agreement_expiry', 'Agreement Expiry'),
  systemNotice('system_notice', 'Business Notice');

  const NotificationAlertType(this.value, this.label);

  final String value;
  final String label;

  static NotificationAlertType fromValue(String? raw) {
    return NotificationAlertType.values.firstWhere(
      (t) => t.value == raw?.toLowerCase().trim(),
      orElse: () => NotificationAlertType.systemNotice,
    );
  }
}

class AppNotificationItem extends Equatable {
  const AppNotificationItem({
    required this.id,
    required this.businessId,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.propertyId,
    this.targetRoute,
    this.isRead = false,
  });

  final String id;
  final String businessId;
  final String? propertyId;
  final NotificationAlertType type;
  final String title;
  final String body;
  final String? targetRoute;
  final bool isRead;
  final DateTime createdAt;

  AppNotificationItem copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    NotificationAlertType? type,
    String? title,
    String? body,
    String? targetRoute,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return AppNotificationItem(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: propertyId ?? this.propertyId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      targetRoute: targetRoute ?? this.targetRoute,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        businessId,
        propertyId,
        type,
        title,
        body,
        targetRoute,
        isRead,
        createdAt,
      ];
}

class ReminderPreferences extends Equatable {
  const ReminderPreferences({
    this.rentRemindersEnabled = true,
    this.complaintAlertsEnabled = true,
    this.agreementExpiryAlertsEnabled = true,
    this.daysBeforeDueReminder = 3,
  });

  final bool rentRemindersEnabled;
  final bool complaintAlertsEnabled;
  final bool agreementExpiryAlertsEnabled;
  final int daysBeforeDueReminder;

  ReminderPreferences copyWith({
    bool? rentRemindersEnabled,
    bool? complaintAlertsEnabled,
    bool? agreementExpiryAlertsEnabled,
    int? daysBeforeDueReminder,
  }) {
    return ReminderPreferences(
      rentRemindersEnabled: rentRemindersEnabled ?? this.rentRemindersEnabled,
      complaintAlertsEnabled:
          complaintAlertsEnabled ?? this.complaintAlertsEnabled,
      agreementExpiryAlertsEnabled:
          agreementExpiryAlertsEnabled ?? this.agreementExpiryAlertsEnabled,
      daysBeforeDueReminder:
          daysBeforeDueReminder ?? this.daysBeforeDueReminder,
    );
  }

  @override
  List<Object?> get props => [
        rentRemindersEnabled,
        complaintAlertsEnabled,
        agreementExpiryAlertsEnabled,
        daysBeforeDueReminder,
      ];
}
