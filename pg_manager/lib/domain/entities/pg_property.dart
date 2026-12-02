import 'package:equatable/equatable.dart';

enum PgCategory {
  coLiving('co_living', 'Co-Living'),
  boys('boys', 'Boys PG'),
  girls('girls', 'Girls PG'),
  studentHostel('student_hostel', 'Student Hostel');

  const PgCategory(this.value, this.label);

  final String value;
  final String label;

  static PgCategory fromValue(String? raw) {
    return PgCategory.values.firstWhere(
      (cat) => cat.value == raw?.toLowerCase().trim(),
      orElse: () => PgCategory.coLiving,
    );
  }
}

class PgProperty extends Equatable {
  const PgProperty({
    required this.id,
    required this.businessId,
    required this.name,
    required this.address,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.contactNumber,
    required this.totalFloors,
    required this.createdAt,
    required this.updatedAt,
    this.pgCategory = PgCategory.coLiving,
    this.imageUrl,
    this.latitude,
    this.longitude,
    this.description,
    this.openingDate,
    this.billingDayOfMonth = 1,
    this.gracePeriodDays = 5,
    this.lateFeeAmount = 0,
    this.noticePeriodDays = 30,
    this.isArchived = false,
  });

  final String id;
  final String businessId;
  final String name;
  final String address;
  final String city;
  final String state;
  final String postalCode;
  final String contactNumber;
  final int totalFloors;
  final PgCategory pgCategory;
  final String? imageUrl;
  final double? latitude;
  final double? longitude;
  final String? description;
  final DateTime? openingDate;
  final int billingDayOfMonth;
  final int gracePeriodDays;
  final double lateFeeAmount;
  final int noticePeriodDays;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get shortLocation => '$address, $city';

  String get fullAddress => '$address, $city, $state - $postalCode';

  bool get hasCoordinates => latitude != null && longitude != null;

  Uri get googleMapsUri {
    if (hasCoordinates) {
      return Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
      );
    }
    final query = Uri.encodeComponent('$name, $fullAddress');
    return Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
  }

  PgProperty copyWith({
    String? id,
    String? businessId,
    String? name,
    String? address,
    String? city,
    String? state,
    String? postalCode,
    String? contactNumber,
    int? totalFloors,
    PgCategory? pgCategory,
    String? imageUrl,
    bool clearImage = false,
    double? latitude,
    bool clearLatitude = false,
    double? longitude,
    bool clearLongitude = false,
    String? description,
    DateTime? openingDate,
    int? billingDayOfMonth,
    int? gracePeriodDays,
    double? lateFeeAmount,
    int? noticePeriodDays,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgProperty(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      name: name ?? this.name,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      contactNumber: contactNumber ?? this.contactNumber,
      totalFloors: totalFloors ?? this.totalFloors,
      pgCategory: pgCategory ?? this.pgCategory,
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      latitude: clearLatitude ? null : (latitude ?? this.latitude),
      longitude: clearLongitude ? null : (longitude ?? this.longitude),
      description: description ?? this.description,
      openingDate: openingDate ?? this.openingDate,
      billingDayOfMonth: billingDayOfMonth ?? this.billingDayOfMonth,
      gracePeriodDays: gracePeriodDays ?? this.gracePeriodDays,
      lateFeeAmount: lateFeeAmount ?? this.lateFeeAmount,
      noticePeriodDays: noticePeriodDays ?? this.noticePeriodDays,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        businessId,
        name,
        address,
        city,
        state,
        postalCode,
        contactNumber,
        totalFloors,
        pgCategory,
        imageUrl,
        latitude,
        longitude,
        description,
        openingDate,
        billingDayOfMonth,
        gracePeriodDays,
        lateFeeAmount,
        noticePeriodDays,
        isArchived,
        createdAt,
        updatedAt,
      ];
}
