import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/property_occupancy_stats.dart';

abstract interface class LocationRepository {
  Future<Result<List<PropertyOccupancyStats>>> getLocationsWithStats({
    required AppUser user,
  });

  Future<Result<PgProperty>> saveLocation({
    required AppUser user,
    required PgProperty property,
    String? localImagePath,
  });

  Future<Result<void>> archiveOrDeleteLocation({
    required AppUser user,
    required String propertyId,
    required bool permanentDelete,
  });
}
