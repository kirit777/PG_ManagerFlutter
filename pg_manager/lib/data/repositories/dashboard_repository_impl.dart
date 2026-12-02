import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/dashboard_local_datasource.dart';
import 'package:pg_manager/data/datasources/dashboard_remote_datasource.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/dashboard_summary.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/repositories/dashboard_repository.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({
    required FirebaseBootstrapService firebaseBootstrap,
    required DashboardLocalDataSource localDataSource,
    DashboardRemoteDataSource? remoteDataSource,
  })  : _firebaseBootstrap = firebaseBootstrap,
        _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final FirebaseBootstrapService _firebaseBootstrap;
  final DashboardLocalDataSource _localDataSource;
  final DashboardRemoteDataSource? _remoteDataSource;

  DashboardRemoteDataSource get _remote =>
      _remoteDataSource ?? DashboardRemoteDataSource();

  @override
  Future<Result<List<PgProperty>>> getAccessibleProperties({
    required AppUser user,
  }) async {
    try {
      if (_firebaseBootstrap.isConfigured) {
        try {
          final remoteList =
              await _remote.fetchAccessibleProperties(user: user);
          await _localDataSource.cacheProperties(
            businessId: user.businessId,
            properties: remoteList,
          );
          return Success<List<PgProperty>>(remoteList);
        } on NetworkException {
          final cached =
              await _localDataSource.getCachedProperties(user: user);
          return Success<List<PgProperty>>(cached);
        }
      }

      final localList = await _localDataSource.getCachedProperties(user: user);
      return Success<List<PgProperty>>(localList);
    } on AppException catch (e) {
      return Err<List<PgProperty>>(
        DatabaseFailure(message: e.message, code: e.code),
      );
    } catch (e, st) {
      AppLogger.error(
        'Error loading accessible PG locations',
        error: e,
        stackTrace: st,
      );
      return const Err<List<PgProperty>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<DashboardSummary>> getDashboardSummary({
    required AppUser user,
    required List<PgProperty> accessibleProperties,
    String? selectedPropertyId,
  }) async {
    try {
      if (_firebaseBootstrap.isConfigured) {
        try {
          final summary = await _remote.fetchDashboardSummary(
            user: user,
            accessibleProperties: accessibleProperties,
            selectedPropertyId: selectedPropertyId,
          );
          await _localDataSource.cacheDashboardSummary(
            businessId: user.businessId,
            propertyId: selectedPropertyId,
            summary: summary,
          );
          return Success<DashboardSummary>(summary);
        } on NetworkException {
          final cachedSummary =
              await _localDataSource.computeLocalDashboardSummary(
            user: user,
            accessibleProperties: accessibleProperties,
            selectedPropertyId: selectedPropertyId,
          );
          return Success<DashboardSummary>(cachedSummary);
        }
      }

      final localSummary = await _localDataSource.computeLocalDashboardSummary(
        user: user,
        accessibleProperties: accessibleProperties,
        selectedPropertyId: selectedPropertyId,
      );
      return Success<DashboardSummary>(localSummary);
    } on AppException catch (e) {
      return Err<DashboardSummary>(
        DatabaseFailure(message: e.message, code: e.code),
      );
    } catch (e, st) {
      AppLogger.error(
        'Error loading dashboard summary',
        error: e,
        stackTrace: st,
      );
      return const Err<DashboardSummary>(UnexpectedFailure());
    }
  }
}
