import 'package:equatable/equatable.dart';

enum ComplaintCategory {
  acNotWorking('ac_not_working', 'AC Not Working'),
  waterLeakage('water_leakage', 'Water Leakage'),
  plumbing('plumbing', 'Plumbing'),
  electricity('electricity', 'Electricity'),
  fanOrLight('fan_or_light', 'Fan or Light Repair'),
  cleaning('cleaning', 'Cleaning'),
  internet('internet', 'Internet'),
  furnitureRepair('furniture_repair', 'Furniture Repair'),
  pestControl('pest_control', 'Pest Control'),
  generalMaintenance('general_maintenance', 'General Maintenance'),
  other('other', 'Other');

  const ComplaintCategory(this.value, this.label);

  final String value;
  final String label;

  static ComplaintCategory fromValue(String? raw) {
    return ComplaintCategory.values.firstWhere(
      (c) => c.value == raw?.toLowerCase().trim(),
      orElse: () => ComplaintCategory.generalMaintenance,
    );
  }
}

enum ComplaintPriority {
  low('low', 'Low'),
  medium('medium', 'Medium'),
  high('high', 'High'),
  urgent('urgent', 'Urgent');

  const ComplaintPriority(this.value, this.label);

  final String value;
  final String label;

  static ComplaintPriority fromValue(String? raw) {
    return ComplaintPriority.values.firstWhere(
      (p) => p.value == raw?.toLowerCase().trim(),
      orElse: () => ComplaintPriority.medium,
    );
  }
}

enum ComplaintStatus {
  open('open', 'Open'),
  assigned('assigned', 'Assigned'),
  inProgress('in_progress', 'In Progress'),
  onHold('on_hold', 'On Hold'),
  resolved('resolved', 'Resolved'),
  cancelled('cancelled', 'Cancelled');

  const ComplaintStatus(this.value, this.label);

  final String value;
  final String label;

  bool get isActiveTicket =>
      this == ComplaintStatus.open ||
      this == ComplaintStatus.assigned ||
      this == ComplaintStatus.inProgress ||
      this == ComplaintStatus.onHold;

  static ComplaintStatus fromValue(String? raw) {
    return ComplaintStatus.values.firstWhere(
      (s) => s.value == raw?.toLowerCase().trim(),
      orElse: () => ComplaintStatus.open,
    );
  }
}

class ComplaintNoteEntry extends Equatable {
  const ComplaintNoteEntry({
    required this.id,
    required this.authorName,
    required this.note,
    required this.createdAt,
    this.statusSnapshot,
  });

  final String id;
  final String authorName;
  final String note;
  final ComplaintStatus? statusSnapshot;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, authorName, note, statusSnapshot, createdAt];
}

class PgComplaint extends Equatable {
  const PgComplaint({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.propertyName,
    required this.category,
    required this.title,
    required this.description,
    required this.priority,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.roomId,
    this.roomNumber,
    this.bedId,
    this.bedNumber,
    this.tenantId,
    this.tenantName,
    this.imagePaths = const <String>[],
    this.assignedEmployeeId,
    this.assignedEmployeeName,
    this.expectedCompletionDate,
    this.resolvedDate,
    this.repairCost = 0,
    this.resolutionDetails,
    this.repairNotes = const <ComplaintNoteEntry>[],
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String propertyName;
  final String? roomId;
  final String? roomNumber;
  final String? bedId;
  final String? bedNumber;
  final String? tenantId;
  final String? tenantName;
  final ComplaintCategory category;
  final String title;
  final String description;
  final List<String> imagePaths;
  final ComplaintPriority priority;
  final ComplaintStatus status;
  final String? assignedEmployeeId;
  final String? assignedEmployeeName;
  final DateTime? expectedCompletionDate;
  final DateTime? resolvedDate;
  final double repairCost;
  final String? resolutionDetails;
  final List<ComplaintNoteEntry> repairNotes;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get locationSubtitle {
    final parts = <String>[propertyName];
    if (roomNumber != null && roomNumber!.trim().isNotEmpty) {
      parts.add('Room ${roomNumber!.trim()}');
    }
    if (bedNumber != null && bedNumber!.trim().isNotEmpty) {
      parts.add(bedNumber!.trim());
    }
    return parts.join(', ');
  }

  PgComplaint copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    String? propertyName,
    String? roomId,
    bool clearRoom = false,
    String? roomNumber,
    String? bedId,
    bool clearBed = false,
    String? bedNumber,
    String? tenantId,
    bool clearTenant = false,
    String? tenantName,
    ComplaintCategory? category,
    String? title,
    String? description,
    List<String>? imagePaths,
    ComplaintPriority? priority,
    ComplaintStatus? status,
    String? assignedEmployeeId,
    String? assignedEmployeeName,
    DateTime? expectedCompletionDate,
    DateTime? resolvedDate,
    double? repairCost,
    String? resolutionDetails,
    List<ComplaintNoteEntry>? repairNotes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgComplaint(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: propertyId ?? this.propertyId,
      propertyName: propertyName ?? this.propertyName,
      roomId: clearRoom ? null : (roomId ?? this.roomId),
      roomNumber: clearRoom ? null : (roomNumber ?? this.roomNumber),
      bedId: clearBed ? null : (bedId ?? this.bedId),
      bedNumber: clearBed ? null : (bedNumber ?? this.bedNumber),
      tenantId: clearTenant ? null : (tenantId ?? this.tenantId),
      tenantName: clearTenant ? null : (tenantName ?? this.tenantName),
      category: category ?? this.category,
      title: title ?? this.title,
      description: description ?? this.description,
      imagePaths: imagePaths ?? this.imagePaths,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      assignedEmployeeId: assignedEmployeeId ?? this.assignedEmployeeId,
      assignedEmployeeName: assignedEmployeeName ?? this.assignedEmployeeName,
      expectedCompletionDate:
          expectedCompletionDate ?? this.expectedCompletionDate,
      resolvedDate: resolvedDate ?? this.resolvedDate,
      repairCost: repairCost ?? this.repairCost,
      resolutionDetails: resolutionDetails ?? this.resolutionDetails,
      repairNotes: repairNotes ?? this.repairNotes,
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
        roomId,
        roomNumber,
        bedId,
        bedNumber,
        tenantId,
        tenantName,
        category,
        title,
        description,
        imagePaths,
        priority,
        status,
        assignedEmployeeId,
        assignedEmployeeName,
        expectedCompletionDate,
        resolvedDate,
        repairCost,
        resolutionDetails,
        repairNotes,
        createdAt,
        updatedAt,
      ];
}

class MaintenanceOverviewSummary extends Equatable {
  const MaintenanceOverviewSummary({
    required this.openCount,
    required this.inProgressCount,
    required this.urgentCount,
    required this.resolvedCount,
    required this.totalRepairCost,
  });

  const MaintenanceOverviewSummary.empty()
      : openCount = 0,
        inProgressCount = 0,
        urgentCount = 0,
        resolvedCount = 0,
        totalRepairCost = 0;

  final int openCount;
  final int inProgressCount;
  final int urgentCount;
  final int resolvedCount;
  final double totalRepairCost;

  @override
  List<Object?> get props => [
        openCount,
        inProgressCount,
        urgentCount,
        resolvedCount,
        totalRepairCost,
      ];
}
