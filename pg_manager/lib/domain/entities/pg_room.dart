import 'package:equatable/equatable.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';

enum RoomSharingType {
  single('single', 'Single', 1),
  double('double', 'Double Sharing', 2),
  triple('triple', 'Triple Sharing', 3),
  four('four', 'Four Sharing', 4),
  fivePlus('five_plus', '5+ Sharing', 5),
  custom('custom', 'Custom Sharing', 2);

  const RoomSharingType(this.value, this.label, this.defaultCapacity);

  final String value;
  final String label;
  final int defaultCapacity;

  static RoomSharingType fromValue(String? raw) {
    return RoomSharingType.values.firstWhere(
      (t) => t.value == raw?.toLowerCase().trim(),
      orElse: () => RoomSharingType.double,
    );
  }
}

enum RoomCategory {
  normal('normal', 'Normal'),
  premium('premium', 'Premium'),
  deluxe('deluxe', 'Deluxe'),
  custom('custom', 'Custom');

  const RoomCategory(this.value, this.label);

  final String value;
  final String label;

  static RoomCategory fromValue(String? raw) {
    return RoomCategory.values.firstWhere(
      (c) => c.value == raw?.toLowerCase().trim(),
      orElse: () => RoomCategory.normal,
    );
  }
}

class PgRoom extends Equatable {
  const PgRoom({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.roomNumber,
    required this.floor,
    required this.sharingType,
    required this.isAc,
    required this.category,
    required this.monthlyRent,
    required this.bedCapacity,
    required this.createdAt,
    required this.updatedAt,
    this.customCategoryLabel,
    this.facilities = const <String>[],
    this.description,
    this.imageUrl,
    this.isArchived = false,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String roomNumber;
  final int floor;
  final RoomSharingType sharingType;
  final bool isAc;
  final RoomCategory category;
  final String? customCategoryLabel;
  final double monthlyRent;
  final int bedCapacity;
  final List<String> facilities;
  final String? description;
  final String? imageUrl;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayCategory {
    if (category == RoomCategory.custom &&
        customCategoryLabel != null &&
        customCategoryLabel!.trim().isNotEmpty) {
      return customCategoryLabel!.trim();
    }
    return category.label;
  }

  String get configurationSummary =>
      '${isAc ? 'AC' : 'Non-AC'} • ${sharingType.label} • $displayCategory';

  String get floorLabel => floor == 0 ? 'Ground Floor' : 'Floor $floor';

  PgRoom copyWith({
    String? id,
    String? businessId,
    String? propertyId,
    String? roomNumber,
    int? floor,
    RoomSharingType? sharingType,
    bool? isAc,
    RoomCategory? category,
    String? customCategoryLabel,
    double? monthlyRent,
    int? bedCapacity,
    List<String>? facilities,
    String? description,
    String? imageUrl,
    bool clearImage = false,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgRoom(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      propertyId: propertyId ?? this.propertyId,
      roomNumber: roomNumber ?? this.roomNumber,
      floor: floor ?? this.floor,
      sharingType: sharingType ?? this.sharingType,
      isAc: isAc ?? this.isAc,
      category: category ?? this.category,
      customCategoryLabel: customCategoryLabel ?? this.customCategoryLabel,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      bedCapacity: bedCapacity ?? this.bedCapacity,
      facilities: facilities ?? this.facilities,
      description: description ?? this.description,
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        businessId,
        propertyId,
        roomNumber,
        floor,
        sharingType,
        isAc,
        category,
        customCategoryLabel,
        monthlyRent,
        bedCapacity,
        facilities,
        description,
        imageUrl,
        isArchived,
        createdAt,
        updatedAt,
      ];
}

enum RoomOccupancyFilter {
  all('All'),
  occupied('Occupied'),
  available('Available');

  const RoomOccupancyFilter(this.label);

  final String label;
}

class RoomWithBeds extends Equatable {
  const RoomWithBeds({
    required this.room,
    required this.beds,
  });

  final PgRoom room;
  final List<PgBed> beds;

  int get totalBeds => beds.length;
  int get occupiedBeds => beds.where((b) => b.isOccupied).length;
  int get availableBeds => beds.where((b) => b.isAvailable).length;

  bool get isFull => totalBeds > 0 && occupiedBeds >= totalBeds;
  bool get isPartial => occupiedBeds > 0 && occupiedBeds < totalBeds;
  bool get hasAvailableBed => availableBeds > 0;

  String get occupancyBadgeLabel {
    if (totalBeds == 0) return 'No Beds';
    if (isFull) return 'Full';
    if (isPartial) return 'Partial';
    return 'Available';
  }

  @override
  List<Object?> get props => [room, beds];
}
