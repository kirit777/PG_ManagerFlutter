import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/utils/app_logger.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/room_local_datasource.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/room_bed_history.dart';
import 'package:pg_manager/domain/repositories/room_repository.dart';

class RoomRepositoryImpl implements RoomRepository {
  RoomRepositoryImpl({
    required RoomLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  final RoomLocalDataSource _localDataSource;

  @override
  Future<Result<List<RoomWithBeds>>> getRoomsWithBeds({
    required AppUser user,
    String? propertyId,
  }) async {
    try {
      final items = await _localDataSource.getRoomsWithBeds(
        user: user,
        propertyId: propertyId,
      );
      return Success<List<RoomWithBeds>>(items);
    } on AppException catch (e) {
      return Err<List<RoomWithBeds>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading rooms and beds', error: e, stackTrace: st);
      return const Err<List<RoomWithBeds>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<List<RoomBedHistory>>> getRoomHistory({
    required AppUser user,
    required String roomId,
  }) async {
    try {
      final history = await _localDataSource.getRoomHistory(
        user: user,
        roomId: roomId,
      );
      return Success<List<RoomBedHistory>>(history);
    } on AppException catch (e) {
      return Err<List<RoomBedHistory>>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error loading room history', error: e, stackTrace: st);
      return const Err<List<RoomBedHistory>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgRoom>> saveRoom({
    required AppUser user,
    required PgRoom room,
    required String propertyName,
    String? localImagePath,
  }) async {
    if (!user.hasPermission(AppPermission.manageRoomsAndBeds)) {
      return const Err<PgRoom>(
        PermissionFailure(
          message: 'You do not have permission to add or edit rooms.',
        ),
      );
    }

    try {
      final saved = await _localDataSource.saveRoom(
        user: user,
        room: room,
        propertyName: propertyName,
        localImagePath: localImagePath,
      );
      return Success<PgRoom>(saved);
    } on AppException catch (e) {
      return Err<PgRoom>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error saving room', error: e, stackTrace: st);
      return const Err<PgRoom>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> archiveOrDeleteRoom({
    required AppUser user,
    required String roomId,
    required String propertyName,
    required bool permanentDelete,
  }) async {
    if (!user.hasPermission(AppPermission.manageRoomsAndBeds) ||
        (permanentDelete && !user.hasPermission(AppPermission.deleteRecords))) {
      return const Err<void>(
        PermissionFailure(
          message: 'You do not have permission to remove rooms.',
        ),
      );
    }

    try {
      await _localDataSource.archiveOrDeleteRoom(
        user: user,
        roomId: roomId,
        propertyName: propertyName,
        permanentDelete: permanentDelete,
      );
      return const Success<void>(null);
    } on AppException catch (e) {
      return Err<void>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error removing room', error: e, stackTrace: st);
      return const Err<void>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgBed>> addBedToRoom({
    required AppUser user,
    required String roomId,
    required String propertyName,
    String? customBedNumber,
    double? customMonthlyRent,
  }) async {
    if (!user.hasPermission(AppPermission.manageRoomsAndBeds)) {
      return const Err<PgBed>(PermissionFailure());
    }

    try {
      final bed = await _localDataSource.addBedToRoom(
        user: user,
        roomId: roomId,
        propertyName: propertyName,
        customBedNumber: customBedNumber,
        customMonthlyRent: customMonthlyRent,
      );
      return Success<PgBed>(bed);
    } on AppException catch (e) {
      return Err<PgBed>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error adding bed to room', error: e, stackTrace: st);
      return const Err<PgBed>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> removeBedSafely({
    required AppUser user,
    required String bedId,
    required String propertyName,
  }) async {
    if (!user.hasPermission(AppPermission.manageRoomsAndBeds)) {
      return const Err<void>(PermissionFailure());
    }

    try {
      await _localDataSource.removeBedSafely(
        user: user,
        bedId: bedId,
        propertyName: propertyName,
      );
      return const Success<void>(null);
    } on AppException catch (e) {
      return Err<void>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error removing bed', error: e, stackTrace: st);
      return const Err<void>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PgBed>> updateBedDetails({
    required AppUser user,
    required String bedId,
    required double monthlyRent,
    required BedStatus status,
    required String propertyName,
    String? notes,
  }) async {
    if (!user.hasPermission(AppPermission.manageRoomsAndBeds)) {
      return const Err<PgBed>(PermissionFailure());
    }

    try {
      final updated = await _localDataSource.updateBedDetails(
        user: user,
        bedId: bedId,
        monthlyRent: monthlyRent,
        status: status,
        propertyName: propertyName,
        notes: notes,
      );
      return Success<PgBed>(updated);
    } on AppException catch (e) {
      return Err<PgBed>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error updating bed', error: e, stackTrace: st);
      return const Err<PgBed>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> assignTenantToBed({
    required AppUser user,
    required String bedId,
    required String tenantId,
    required String tenantName,
    required String propertyName,
    String? tenantPhone,
    double? agreedMonthlyRent,
  }) async {
    if (!user.hasPermission(AppPermission.manageRoomsAndBeds) &&
        !user.hasPermission(AppPermission.manageTenants)) {
      return const Err<void>(PermissionFailure());
    }

    try {
      await _localDataSource.assignTenantToBed(
        user: user,
        bedId: bedId,
        tenantId: tenantId,
        tenantName: tenantName,
        propertyName: propertyName,
        tenantPhone: tenantPhone,
        agreedMonthlyRent: agreedMonthlyRent,
      );
      return const Success<void>(null);
    } on AppException catch (e) {
      return Err<void>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error assigning tenant to bed', error: e, stackTrace: st);
      return const Err<void>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> transferTenantBetweenBeds({
    required AppUser user,
    required String sourceBedId,
    required String targetBedId,
    required String propertyName,
  }) async {
    if (!user.hasPermission(AppPermission.manageRoomsAndBeds) &&
        !user.hasPermission(AppPermission.manageTenants)) {
      return const Err<void>(PermissionFailure());
    }

    try {
      await _localDataSource.transferTenantBetweenBeds(
        user: user,
        sourceBedId: sourceBedId,
        targetBedId: targetBedId,
        propertyName: propertyName,
      );
      return const Success<void>(null);
    } on AppException catch (e) {
      return Err<void>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error transferring tenant', error: e, stackTrace: st);
      return const Err<void>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> vacateBed({
    required AppUser user,
    required String bedId,
    required String propertyName,
  }) async {
    if (!user.hasPermission(AppPermission.manageRoomsAndBeds) &&
        !user.hasPermission(AppPermission.manageTenants)) {
      return const Err<void>(PermissionFailure());
    }

    try {
      await _localDataSource.vacateBed(
        user: user,
        bedId: bedId,
        propertyName: propertyName,
      );
      return const Success<void>(null);
    } on AppException catch (e) {
      return Err<void>(_mapException(e));
    } catch (e, st) {
      AppLogger.error('Error vacating bed', error: e, stackTrace: st);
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
