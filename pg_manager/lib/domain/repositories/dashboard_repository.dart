import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/dashboard_summary.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';

abstract interface class DashboardRepository {
  Future<Result<List<PgProperty>>> getAccessibleProperties({
    required AppUser user,
  });

  Future<Result<DashboardSummary>> getDashboardSummary({
    required AppUser user,
    required List<PgProperty> accessibleProperties,
    String? selectedPropertyId,
  });
}
