import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/room_bed_history.dart';

abstract interface class RoomRepository {
  Future<Result<List<RoomWithBeds>>> getRoomsWithBeds({
    required AppUser user,
    String? propertyId,
  });

  Future<Result<List<RoomBedHistory>>> getRoomHistory({
    required AppUser user,
    required String roomId,
  });

  Future<Result<PgRoom>> saveRoom({
    required AppUser user,
    required PgRoom room,
    required String propertyName,
    String? localImagePath,
  });

  Future<Result<void>> archiveOrDeleteRoom({
    required AppUser user,
    required String roomId,
    required String propertyName,
    required bool permanentDelete,
  });

  Future<Result<PgBed>> addBedToRoom({
    required AppUser user,
    required String roomId,
    required String propertyName,
    String? customBedNumber,
    double? customMonthlyRent,
  });

  Future<Result<void>> removeBedSafely({
    required AppUser user,
    required String bedId,
    required String propertyName,
  });

  Future<Result<PgBed>> updateBedDetails({
    required AppUser user,
    required String bedId,
    required double monthlyRent,
    required BedStatus status,
    required String propertyName,
    String? notes,
  });

  Future<Result<void>> assignTenantToBed({
    required AppUser user,
    required String bedId,
    required String tenantId,
    required String tenantName,
    required String propertyName,
    String? tenantPhone,
    double? agreedMonthlyRent,
  });

  Future<Result<void>> transferTenantBetweenBeds({
    required AppUser user,
    required String sourceBedId,
    required String targetBedId,
    required String propertyName,
  });

  Future<Result<void>> vacateBed({
    required AppUser user,
    required String bedId,
    required String propertyName,
  });
}
