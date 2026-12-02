import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/location_local_datasource.dart';
import 'package:pg_manager/data/datasources/location_remote_datasource.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/property_occupancy_stats.dart';
import 'package:pg_manager/domain/repositories/location_repository.dart';

class LocationRepositoryImpl implements LocationRepository {
  LocationRepositoryImpl({
    required FirebaseBootstrapService firebaseBootstrap,
    required LocationLocalDataSource localDataSource,
    LocationRemoteDataSource? remoteDataSource,
  })  : _firebaseBootstrap = firebaseBootstrap,
        _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final FirebaseBootstrapService _firebaseBootstrap;
  final LocationLocalDataSource _localDataSource;
  final LocationRemoteDataSource? _remoteDataSource;

  LocationRemoteDataSource get _remote =>
      _remoteDataSource ?? LocationRemoteDataSource();

  @override
  Future<Result<List<PropertyOccupancyStats>>> getLocationsWithStats({
    required AppUser user,
  }) async {
    try {
      if (_firebaseBootstrap.isConfigured) {
        try {
          final remoteStats =
              await _remote.fetchLocationsWithStats(user: user);
          for (final item in remoteStats) {
            await _localDataSource.upsertCachedProperty(
              businessId: user.businessId,
              property: PgPropertyModel.fromEntity(item.property),
            );
          }
          return Success<List<PropertyOccupancyStats>>(remoteStats);
        } on NetworkException {
          final cached =
              await _localDataSource.getLocationsWithStats(user: user);
          return Success<List<PropertyOccupancyStats>>(cached);
        }
      }

      final localStats =
          await _localDataSource.getLocationsWithStats(user: user);
      return Success<List<PropertyOccupancyStats>>(localStats);
    } on AppException catch (e) {
      return Err<List<PropertyOccupancyStats>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading PG locations', error: e, stackTrace: st);
      return const Err<List<PropertyOccupancyStats>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgProperty>> saveLocation({
    required AppUser user,
    required PgProperty property,
    String? localImagePath,
  }) async {
    if (!user.hasPermission(AppPermission.manageLocations)) {
      return const Err<PgProperty>(
        PermissionFailure(
          message: 'Only the business owner can add or edit PG locations.',
        ),
      );
    }

    try {
      final PgPropertyModel saved;
      if (_firebaseBootstrap.isConfigured) {
        saved = await _remote.saveLocation(
          user: user,
          property: property,
          localImagePath: localImagePath,
        );
        await _localDataSource.upsertCachedProperty(
          businessId: user.businessId,
          property: saved,
        );
      } else {
        saved = await _localDataSource.saveLocation(
          user: user,
          property: property,
          localImagePath: localImagePath,
        );
      }
      return Success<PgProperty>(saved);
    } on AppException catch (e) {
      return Err<PgProperty>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error saving PG location', error: e, stackTrace: st);
      return const Err<PgProperty>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> archiveOrDeleteLocation({
    required AppUser user,
    required String propertyId,
    required bool permanentDelete,
  }) async {
    if (!user.hasPermission(AppPermission.manageLocations) ||
        (permanentDelete && !user.hasPermission(AppPermission.deleteRecords))) {
      return const Err<void>(
        PermissionFailure(
          message: 'You do not have permission to archive or delete locations.',
        ),
      );
    }

    try {
      if (_firebaseBootstrap.isConfigured) {
        await _remote.archiveOrDeleteLocation(
          user: user,
          propertyId: propertyId,
          permanentDelete: permanentDelete,
        );
      }
      await _localDataSource.archiveOrDeleteLocation(
        user: user,
        propertyId: propertyId,
        permanentDelete: permanentDelete,
      );
      return const Success<void>(null);
    } on AppException catch (e) {
      return Err<void>(_mapException(e));
    } catch (e, st) {
      AppLogger.error(
        'Error archiving/deleting PG location',
        error: e,
        stackTrace: st,
      );
      return const Err<void>(UnexpectedFailure());
    }
  }

  Failure _mapException(AppException exception) {
    return switch (exception) {
      AuthException(:final message, :final code) =>
        AuthFailure(message: message, code: code),
      NetworkException(:final message, :final code) =>
        NetworkFailure(message: message, code: code),
      DatabaseException(:final message, :final code) =>
        DatabaseFailure(message: message, code: code),
      StorageException(:final message, :final code) =>
        StorageFailure(message: message, code: code),
      PermissionDeniedException(:final message, :final code) =>
        PermissionFailure(message: message, code: code),
      ValidationException(:final message, :final code) =>
        ValidationFailure(message: message, code: code),
      CacheException(:final message, :final code) =>
        CacheFailure(message: message, code: code),
    };
  }
}
