import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/report_analytics.dart';

abstract interface class ReportRepository {
  Future<Result<ReportAnalyticsSummary>> getAnalyticsSummary({
    required AppUser user,
    required ReportPeriod period,
    String? propertyId,
  });
}
