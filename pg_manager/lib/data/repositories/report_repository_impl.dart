import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/report_local_datasource.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/report_analytics.dart';
import 'package:pg_manager/domain/repositories/report_repository.dart';

class ReportRepositoryImpl implements ReportRepository {
  ReportRepositoryImpl({
    required ReportLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  final ReportLocalDataSource _localDataSource;

  @override
  Future<Result<ReportAnalyticsSummary>> getAnalyticsSummary({
    required AppUser user,
    required ReportPeriod period,
    String? propertyId,
  }) async {
    if (!user.hasPermission(AppPermission.viewFinancialReports)) {
      return const Err<ReportAnalyticsSummary>(
        PermissionFailure(
          message: 'Your role is not authorized to view financial reports.',
        ),
      );
    }

    try {
      final summary = await _localDataSource.buildAnalyticsSummary(
        user: user,
        period: period,
        propertyId: propertyId,
      );
      return Success<ReportAnalyticsSummary>(summary);
    } on AppException catch (e) {
      return Err<ReportAnalyticsSummary>(
        DatabaseFailure(message: e.message, code: e.code),
      );
    } catch (e, st) {
      AppLogger.error('Error building report analytics', error: e, stackTrace: st);
      return const Err<ReportAnalyticsSummary>(UnexpectedFailure());
    }
  }
}
