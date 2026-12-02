import 'package:equatable/equatable.dart';

class RoomBedHistory extends Equatable {
  const RoomBedHistory({
    required this.id,
    required this.businessId,
    required this.propertyId,
    required this.roomId,
    required this.roomNumber,
    required this.title,
    required this.details,
    required this.actorName,
    required this.createdAt,
    this.bedId,
    this.bedNumber,
  });

  final String id;
  final String businessId;
  final String propertyId;
  final String roomId;
  final String roomNumber;
  final String? bedId;
  final String? bedNumber;
  final String title;
  final String details;
  final String actorName;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
        id,
        businessId,
        propertyId,
        roomId,
        roomNumber,
        bedId,
        bedNumber,
        title,
        details,
        actorName,
        createdAt,
      ];
}
