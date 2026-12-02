import 'package:equatable/equatable.dart';

enum ActivityType {
  tenantCheckedIn('tenant_checked_in', 'Tenant Checked In'),
  tenantCheckedOut('tenant_checked_out', 'Tenant Checked Out'),
  rentCollected('rent_collected', 'Rent Collected'),
  complaintRaised('complaint_raised', 'New Complaint'),
  complaintResolved('complaint_resolved', 'Complaint Resolved'),
  expenseAdded('expense_added', 'Expense Added'),
  salaryPaid('salary_paid', 'Salary Paid'),
  locationUpdated('location_updated', 'Property Updated');

  const ActivityType(this.value, this.label);

  final String value;
  final String label;

  static ActivityType fromValue(String? raw) {
    return ActivityType.values.firstWhere(
      (type) => type.value == raw?.toLowerCase().trim(),
      orElse: () => ActivityType.locationUpdated,
    );
  }
}

class ActivityLog extends Equatable {
  const ActivityLog({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.propertyName,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.actorName,
    required this.createdAt,
    this.amount,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String propertyName;
  final ActivityType type;
  final String title;
  final String subtitle;
  final double? amount;
  final String actorName;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
        id,
        businessId,
        propertyId,
        propertyName,
        type,
        title,
        subtitle,
        amount,
        actorName,
        createdAt,
      ];
}
