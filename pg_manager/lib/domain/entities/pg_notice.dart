import 'package:equatable/equatable.dart';

enum NoticeCategory {
  general('general', 'General'),
  rentReminder('rent_reminder', 'Rent Reminder'),
  maintenance('maintenance', 'Maintenance'),
  houseRules('house_rules', 'House Rules'),
  event('event', 'Event');

  const NoticeCategory(this.value, this.label);

  final String value;
  final String label;

  static NoticeCategory fromValue(String? raw) {
    return NoticeCategory.values.firstWhere(
      (c) => c.value == raw?.toLowerCase().trim(),
      orElse: () => NoticeCategory.general,
    );
  }
}

class PgNotice extends Equatable {
  const PgNotice({
    required this.id,
    required this.businessId,
    required this.title,
    required this.message,
    required this.category,
    required this.publishedBy,
    required this.createdAt,
    required this.updatedAt,
    this.propertyId,
    this.propertyName = 'All Locations',
    this.isPinned = false,
  });

  final String id;
  final String businessId;
  final String? propertyId;
  final String propertyName;
  final String title;
  final String message;
  final NoticeCategory category;
  final bool isPinned;
  final String publishedBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  PgNotice copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    bool clearProperty = false,
    String? propertyName,
    String? title,
    String? message,
    NoticeCategory? category,
    bool? isPinned,
    String? publishedBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgNotice(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: clearProperty ? null : (propertyId ?? this.propertyId),
      propertyName: propertyName ?? this.propertyName,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      isPinned: isPinned ?? this.isPinned,
      publishedBy: publishedBy ?? this.publishedBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        businessId,
        propertyId,
        propertyName,
        title,
        message,
        category,
        isPinned,
        publishedBy,
        createdAt,
        updatedAt,
      ];
}
