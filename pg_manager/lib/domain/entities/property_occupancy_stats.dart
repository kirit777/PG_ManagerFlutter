import 'package:equatable/equatable.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';

class PropertyOccupancyStats extends Equatable {
  const PropertyOccupancyStats({
    required this.property,
    required this.totalRooms,
    required this.totalBeds,
    required this.occupiedBeds,
  });

  final PgProperty property;
  final int totalRooms;
  final int totalBeds;
  final int occupiedBeds;

  int get availableBeds => (totalBeds - occupiedBeds).clamp(0, totalBeds);

  double get occupancyRatio => totalBeds <= 0 ? 0.0 : occupiedBeds / totalBeds;

  @override
  List<Object?> get props => [property, totalRooms, totalBeds, occupiedBeds];
}
