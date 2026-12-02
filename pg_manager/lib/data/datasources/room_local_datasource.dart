import 'dart:convert';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_bed_model.dart';
import 'package:pg_manager/data/models/pg_room_model.dart';
import 'package:pg_manager/data/models/room_bed_history_model.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/room_bed_history.dart';
import 'package:uuid/uuid.dart';

typedef JsonMap = Map<String, dynamic>;

class RoomLocalDataSource {
  RoomLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;
  final Uuid _uuid = const Uuid();

  static String _roomsKey(String businessId) => 'rooms_$businessId';
  static String _bedsKey(String businessId) => 'beds_$businessId';
  static String _historyKey(String businessId) => 'room_bed_history_$businessId';
  static String _activitiesKey(String businessId) => 'activities_$businessId';

  Future<List<RoomWithBeds>> getRoomsWithBeds({
    required AppUser user,
    String? propertyId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final rooms = _readMapList(box.get(_roomsKey(user.businessId)))
        .map((m) => PgRoomModel.fromMap(m))
        .where((r) => !r.isArchived && user.canAccessProperty(r.propertyId))
        .where((r) => propertyId == null || r.propertyId == propertyId)
        .toList()
      ..sort((a, b) => a.roomNumber.compareTo(b.roomNumber));

    final allBeds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();

    final bedsByRoom = <String, List<PgBed>>{};
    for (final bed in allBeds) {
      bedsByRoom.putIfAbsent(bed.roomId, () => <PgBed>[]).add(bed);
    }

    return rooms.map((room) {
      final beds = (bedsByRoom[room.id] ?? <PgBed>[])
        ..sort((a, b) => a.bedNumber.compareTo(b.bedNumber));
      return RoomWithBeds(room: room, beds: beds);
    }).toList();
  }

  Future<List<RoomBedHistory>> getRoomHistory({
    required AppUser user,
    required String roomId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final entries = _readMapList(box.get(_historyKey(user.businessId)))
        .map((m) => RoomBedHistoryModel.fromMap(m))
        .where((h) => h.roomId == roomId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  Future<PgRoomModel> saveRoom({
    required AppUser user,
    required PgRoom room,
    required String propertyName,
    String? localImagePath,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final rooms = _readMapList(box.get(_roomsKey(user.businessId)))
        .map((m) => PgRoomModel.fromMap(m))
        .toList();
    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();

    final isNew = room.id.trim().isEmpty;
    final duplicateExists = rooms.any(
      (r) =>
          !r.isArchived &&
          r.propertyId == room.propertyId &&
          r.id != room.id &&
          r.roomNumber.trim().toLowerCase() ==
              room.roomNumber.trim().toLowerCase(),
    );

    if (duplicateExists) {
      throw ValidationException(
        'Room ${room.roomNumber.trim()} already exists in $propertyName.',
        code: 'duplicate-room-number',
      );
    }

    final now = DateTime.now();
    final roomId = isNew ? 'room_${_uuid.v4()}' : room.id;
    final resolvedImage =
        (localImagePath != null && localImagePath.trim().isNotEmpty)
            ? localImagePath.trim()
            : room.imageUrl;

    var finalCapacity = room.bedCapacity;
    if (!isNew) {
      final existingBedsCount = beds.where((b) => b.roomId == roomId).length;
      if (existingBedsCount > 0) {
        finalCapacity = existingBedsCount;
      }
    }

    final model = PgRoomModel(
      id: roomId,
      businessId: user.businessId,
      propertyId: room.propertyId,
      roomNumber: room.roomNumber.trim(),
      floor: room.floor,
      sharingType: room.sharingType,
      isAc: room.isAc,
      category: room.category,
      customCategoryLabel: room.customCategoryLabel?.trim(),
      monthlyRent: room.monthlyRent,
      bedCapacity: finalCapacity,
      facilities: room.facilities,
      description: room.description?.trim(),
      imageUrl: resolvedImage,
      isArchived: false,
      createdAt: isNew ? now : room.createdAt,
      updatedAt: now,
    );

    final updatedRooms = <PgRoomModel>[];
    var replaced = false;
    for (final existing in rooms) {
      if (existing.id == roomId) {
        updatedRooms.add(model);
        replaced = true;
      } else {
        updatedRooms.add(existing);
      }
    }
    if (!replaced) {
      updatedRooms.add(model);
    }

    final updatedBeds = List<PgBedModel>.from(beds);
    if (isNew) {
      for (var i = 1; i <= model.bedCapacity; i++) {
        updatedBeds.add(
          PgBedModel(
            id: 'bed_${_uuid.v4()}',
            businessId: user.businessId,
            propertyId: model.propertyId,
            roomId: roomId,
            roomNumber: model.roomNumber,
            bedNumber: 'Bed $i',
            monthlyRent: model.monthlyRent,
            status: BedStatus.available,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    } else {
      for (var i = 0; i < updatedBeds.length; i++) {
        if (updatedBeds[i].roomId == roomId) {
          updatedBeds[i] = PgBedModel.fromEntity(
            updatedBeds[i].copyWith(
              roomNumber: model.roomNumber,
              updatedAt: now,
            ),
          );
        }
      }
    }

    await box.put(
      _roomsKey(user.businessId),
      jsonEncode(updatedRooms.map((e) => e.toCacheMap()).toList()),
    );
    await box.put(
      _bedsKey(user.businessId),
      jsonEncode(updatedBeds.map((e) => e.toCacheMap()).toList()),
    );

    await _appendHistory(
      businessId: user.businessId,
      entry: RoomBedHistoryModel(
        id: 'hist_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: model.propertyId,
        roomId: roomId,
        roomNumber: model.roomNumber,
        title: isNew ? 'Room Created' : 'Room Details Updated',
        details: isNew
            ? 'Created ${model.configurationSummary} with ${model.bedCapacity} beds at ${AppFormatters.currency(model.monthlyRent)}/bed.'
            : 'Updated room configuration (${model.configurationSummary}).',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: model.propertyId,
        propertyName: propertyName,
        type: ActivityType.locationUpdated,
        title: isNew
            ? 'Room ${model.roomNumber} added'
            : 'Room ${model.roomNumber} updated',
        subtitle: '$propertyName • ${model.bedCapacity} Beds',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return model;
  }

  Future<void> archiveOrDeleteRoom({
    required AppUser user,
    required String roomId,
    required String propertyName,
    required bool permanentDelete,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();

    final roomBeds = beds.where((b) => b.roomId == roomId).toList();
    if (roomBeds.any((b) => b.isProtectedFromDeletion)) {
      throw const ValidationException(
        'Cannot remove a room that has occupied or reserved beds. Vacate or transfer active tenants first.',
        code: 'room-has-occupied-beds',
      );
    }

    final rooms = _readMapList(box.get(_roomsKey(user.businessId)))
        .map((m) => PgRoomModel.fromMap(m))
        .toList();

    final now = DateTime.now();
    String roomNumber = '';
    String propertyId = '';
    final updatedRooms = <PgRoomModel>[];

    for (final room in rooms) {
      if (room.id == roomId) {
        roomNumber = room.roomNumber;
        propertyId = room.propertyId;
        if (!permanentDelete) {
          updatedRooms.add(
            PgRoomModel.fromEntity(
              room.copyWith(isArchived: true, updatedAt: now),
            ),
          );
        }
      } else {
        updatedRooms.add(room);
      }
    }

    final remainingBeds = beds.where((b) => b.roomId != roomId).toList();

    await box.put(
      _roomsKey(user.businessId),
      jsonEncode(updatedRooms.map((e) => e.toCacheMap()).toList()),
    );
    await box.put(
      _bedsKey(user.businessId),
      jsonEncode(remainingBeds.map((e) => e.toCacheMap()).toList()),
    );

    if (propertyId.isNotEmpty) {
      await _appendHistory(
        businessId: user.businessId,
        entry: RoomBedHistoryModel(
          id: 'hist_${_uuid.v4()}',
          businessId: user.businessId,
          propertyId: propertyId,
          roomId: roomId,
          roomNumber: roomNumber,
          title: permanentDelete ? 'Room Deleted' : 'Room Archived',
          details: 'Room $roomNumber removed from active inventory.',
          actorName: user.fullName,
          createdAt: now,
        ),
      );
    }
  }

  Future<PgBedModel> addBedToRoom({
    required AppUser user,
    required String roomId,
    required String propertyName,
    String? customBedNumber,
    double? customMonthlyRent,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final rooms = _readMapList(box.get(_roomsKey(user.businessId)))
        .map((m) => PgRoomModel.fromMap(m))
        .toList();
    final roomIndex = rooms.indexWhere((r) => r.id == roomId);
    if (roomIndex == -1) {
      throw const DatabaseException('Room not found.');
    }

    final room = rooms[roomIndex];
    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();
    final roomBeds = beds.where((b) => b.roomId == roomId).toList();

    final nextNumber = (customBedNumber != null &&
            customBedNumber.trim().isNotEmpty)
        ? customBedNumber.trim()
        : 'Bed ${roomBeds.length + 1}';

    if (roomBeds.any(
      (b) => b.bedNumber.trim().toLowerCase() == nextNumber.toLowerCase(),
    )) {
      throw ValidationException(
        '$nextNumber already exists in Room ${room.roomNumber}.',
      );
    }

    final now = DateTime.now();
    final newBed = PgBedModel(
      id: 'bed_${_uuid.v4()}',
      businessId: user.businessId,
      propertyId: room.propertyId,
      roomId: room.id,
      roomNumber: room.roomNumber,
      bedNumber: nextNumber,
      monthlyRent: customMonthlyRent ?? room.monthlyRent,
      status: BedStatus.available,
      createdAt: now,
      updatedAt: now,
    );

    beds.add(newBed);
    rooms[roomIndex] = PgRoomModel.fromEntity(
      room.copyWith(
        bedCapacity: roomBeds.length + 1,
        updatedAt: now,
      ),
    );

    await box.put(
      _bedsKey(user.businessId),
      jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
    );
    await box.put(
      _roomsKey(user.businessId),
      jsonEncode(rooms.map((e) => e.toCacheMap()).toList()),
    );

    await _appendHistory(
      businessId: user.businessId,
      entry: RoomBedHistoryModel(
        id: 'hist_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: room.propertyId,
        roomId: room.id,
        roomNumber: room.roomNumber,
        bedId: newBed.id,
        bedNumber: newBed.bedNumber,
        title: 'Bed Added (${newBed.bedNumber})',
        details:
            'Added ${newBed.bedNumber} at ${AppFormatters.currency(newBed.monthlyRent)}/month.',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return newBed;
  }

  Future<void> removeBedSafely({
    required AppUser user,
    required String bedId,
    required String propertyName,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();
    final targetIndex = beds.indexWhere((b) => b.id == bedId);
    if (targetIndex == -1) {
      throw const DatabaseException('Bed not found.');
    }

    final targetBed = beds[targetIndex];
    if (targetBed.isProtectedFromDeletion) {
      throw ValidationException(
        'Cannot remove ${targetBed.bedNumber} because it is currently ${targetBed.status.label.toLowerCase()}. Vacate or transfer the tenant first.',
        code: 'bed-occupied',
      );
    }

    final roomBedsCount =
        beds.where((b) => b.roomId == targetBed.roomId).length;
    if (roomBedsCount <= 1) {
      throw const ValidationException(
        'A room must have at least 1 bed. Archive the room instead if it is no longer active.',
        code: 'minimum-one-bed-required',
      );
    }

    beds.removeAt(targetIndex);
    final now = DateTime.now();

    final rooms = _readMapList(box.get(_roomsKey(user.businessId)))
        .map((m) => PgRoomModel.fromMap(m))
        .toList();
    final roomIndex = rooms.indexWhere((r) => r.id == targetBed.roomId);
    if (roomIndex != -1) {
      rooms[roomIndex] = PgRoomModel.fromEntity(
        rooms[roomIndex].copyWith(
          bedCapacity: roomBedsCount - 1,
          updatedAt: now,
        ),
      );
    }

    await box.put(
      _bedsKey(user.businessId),
      jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
    );
    await box.put(
      _roomsKey(user.businessId),
      jsonEncode(rooms.map((e) => e.toCacheMap()).toList()),
    );

    await _appendHistory(
      businessId: user.businessId,
      entry: RoomBedHistoryModel(
        id: 'hist_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: targetBed.propertyId,
        roomId: targetBed.roomId,
        roomNumber: targetBed.roomNumber,
        bedId: targetBed.id,
        bedNumber: targetBed.bedNumber,
        title: 'Bed Removed (${targetBed.bedNumber})',
        details: 'Safely removed vacant ${targetBed.bedNumber}.',
        actorName: user.fullName,
        createdAt: now,
      ),
    );
  }

  Future<PgBedModel> updateBedDetails({
    required AppUser user,
    required String bedId,
    required double monthlyRent,
    required BedStatus status,
    required String propertyName,
    String? notes,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();
    final index = beds.indexWhere((b) => b.id == bedId);
    if (index == -1) {
      throw const DatabaseException('Bed not found.');
    }

    final current = beds[index];
    if (current.isOccupied && status != BedStatus.occupied) {
      throw const ValidationException(
        'Cannot change status of an occupied bed directly. Use Vacate or Transfer Tenant instead.',
      );
    }
    if (!current.isOccupied && status == BedStatus.occupied) {
      throw const ValidationException(
        'Use Assign Tenant to mark a bed as Occupied.',
      );
    }

    final now = DateTime.now();
    final updated = PgBedModel.fromEntity(
      current.copyWith(
        monthlyRent: monthlyRent,
        status: status,
        notes: notes?.trim(),
        updatedAt: now,
      ),
    );

    beds[index] = updated;
    await box.put(
      _bedsKey(user.businessId),
      jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
    );

    await _appendHistory(
      businessId: user.businessId,
      entry: RoomBedHistoryModel(
        id: 'hist_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: current.propertyId,
        roomId: current.roomId,
        roomNumber: current.roomNumber,
        bedId: current.id,
        bedNumber: current.bedNumber,
        title: '${current.bedNumber} Updated',
        details:
            'Rent set to ${AppFormatters.currency(monthlyRent)}/mo • Status: ${status.label}.',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return updated;
  }

  Future<void> assignTenantToBed({
    required AppUser user,
    required String bedId,
    required String tenantId,
    required String tenantName,
    required String propertyName,
    String? tenantPhone,
    double? agreedMonthlyRent,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();
    final index = beds.indexWhere((b) => b.id == bedId);
    if (index == -1) {
      throw const DatabaseException('Target bed not found.');
    }

    final bed = beds[index];
    if (bed.isOccupied) {
      throw ValidationException(
        '${bed.bedNumber} is already occupied by ${bed.tenantName ?? 'another tenant'}.',
      );
    }

    final now = DateTime.now();
    final finalRent = agreedMonthlyRent ?? bed.monthlyRent;
    beds[index] = PgBedModel.fromEntity(
      bed.copyWith(
        status: BedStatus.occupied,
        tenantId: tenantId.trim().isEmpty ? 'ten_${_uuid.v4()}' : tenantId.trim(),
        tenantName: tenantName.trim(),
        tenantPhone: tenantPhone?.trim(),
        monthlyRent: finalRent,
        updatedAt: now,
      ),
    );

    await box.put(
      _bedsKey(user.businessId),
      jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
    );

    await _appendHistory(
      businessId: user.businessId,
      entry: RoomBedHistoryModel(
        id: 'hist_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: bed.propertyId,
        roomId: bed.roomId,
        roomNumber: bed.roomNumber,
        bedId: bed.id,
        bedNumber: bed.bedNumber,
        title: 'Tenant Checked In (${bed.bedNumber})',
        details:
            '${tenantName.trim()} assigned to Room ${bed.roomNumber} (${bed.bedNumber}) at ${AppFormatters.currency(finalRent)}/mo.',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: bed.propertyId,
        propertyName: propertyName,
        type: ActivityType.tenantCheckedIn,
        title: '${tenantName.trim()} checked in',
        subtitle: 'Room ${bed.roomNumber} • ${bed.bedNumber}',
        amount: finalRent,
        actorName: user.fullName,
        createdAt: now,
      ),
    );
  }

  Future<void> transferTenantBetweenBeds({
    required AppUser user,
    required String sourceBedId,
    required String targetBedId,
    required String propertyName,
  }) async {
    await _cacheService.initialize();
    if (sourceBedId == targetBedId) {
      throw const ValidationException('Select a different target bed.');
    }

    final box = _cacheService.box(StorageKeys.dashboardBox);
    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();

    final sourceIdx = beds.indexWhere((b) => b.id == sourceBedId);
    final targetIdx = beds.indexWhere((b) => b.id == targetBedId);
    if (sourceIdx == -1 || targetIdx == -1) {
      throw const DatabaseException('Source or target bed not found.');
    }

    final sourceBed = beds[sourceIdx];
    final targetBed = beds[targetIdx];

    if (!sourceBed.isOccupied || sourceBed.tenantName == null) {
      throw const ValidationException('Source bed has no active tenant to transfer.');
    }
    if (targetBed.isOccupied) {
      throw ValidationException(
        'Target ${targetBed.bedNumber} in Room ${targetBed.roomNumber} is already occupied.',
      );
    }

    final now = DateTime.now();
    final movingTenantId = sourceBed.tenantId;
    final movingTenantName = sourceBed.tenantName!;
    final movingTenantPhone = sourceBed.tenantPhone;

    beds[sourceIdx] = PgBedModel.fromEntity(
      sourceBed.copyWith(
        status: BedStatus.available,
        clearTenant: true,
        updatedAt: now,
      ),
    );

    beds[targetIdx] = PgBedModel.fromEntity(
      targetBed.copyWith(
        status: BedStatus.occupied,
        tenantId: movingTenantId,
        tenantName: movingTenantName,
        tenantPhone: movingTenantPhone,
        updatedAt: now,
      ),
    );

    await box.put(
      _bedsKey(user.businessId),
      jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
    );

    await _appendHistory(
      businessId: user.businessId,
      entry: RoomBedHistoryModel(
        id: 'hist_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: sourceBed.propertyId,
        roomId: sourceBed.roomId,
        roomNumber: sourceBed.roomNumber,
        bedId: sourceBed.id,
        bedNumber: sourceBed.bedNumber,
        title: 'Tenant Transferred Out',
        details:
            '$movingTenantName moved from Room ${sourceBed.roomNumber} (${sourceBed.bedNumber}) to Room ${targetBed.roomNumber} (${targetBed.bedNumber}).',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    if (targetBed.roomId != sourceBed.roomId) {
      await _appendHistory(
        businessId: user.businessId,
        entry: RoomBedHistoryModel(
          id: 'hist_${_uuid.v4()}',
          businessId: user.businessId,
          propertyId: targetBed.propertyId,
          roomId: targetBed.roomId,
          roomNumber: targetBed.roomNumber,
          bedId: targetBed.id,
          bedNumber: targetBed.bedNumber,
          title: 'Tenant Transferred In',
          details:
              '$movingTenantName transferred into Room ${targetBed.roomNumber} (${targetBed.bedNumber}) from Room ${sourceBed.roomNumber}.',
          actorName: user.fullName,
          createdAt: now,
        ),
      );
    }

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: targetBed.propertyId,
        propertyName: propertyName,
        type: ActivityType.locationUpdated,
        title: '$movingTenantName transferred',
        subtitle:
            'Room ${sourceBed.roomNumber} → Room ${targetBed.roomNumber} (${targetBed.bedNumber})',
        actorName: user.fullName,
        createdAt: now,
      ),
    );
  }

  Future<void> vacateBed({
    required AppUser user,
    required String bedId,
    required String propertyName,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();

    final index = beds.indexWhere((b) => b.id == bedId);
    if (index == -1) {
      throw const DatabaseException('Bed not found.');
    }

    final bed = beds[index];
    final departingTenant = bed.tenantName ?? 'Tenant';
    final now = DateTime.now();

    beds[index] = PgBedModel.fromEntity(
      bed.copyWith(
        status: BedStatus.available,
        clearTenant: true,
        updatedAt: now,
      ),
    );

    await box.put(
      _bedsKey(user.businessId),
      jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
    );

    await _appendHistory(
      businessId: user.businessId,
      entry: RoomBedHistoryModel(
        id: 'hist_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: bed.propertyId,
        roomId: bed.roomId,
        roomNumber: bed.roomNumber,
        bedId: bed.id,
        bedNumber: bed.bedNumber,
        title: 'Tenant Checked Out (${bed.bedNumber})',
        details: '$departingTenant vacated Room ${bed.roomNumber} (${bed.bedNumber}).',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: bed.propertyId,
        propertyName: propertyName,
        type: ActivityType.tenantCheckedOut,
        title: '$departingTenant checked out',
        subtitle: 'Room ${bed.roomNumber} • ${bed.bedNumber}',
        actorName: user.fullName,
        createdAt: now,
      ),
    );
  }

  Future<void> _appendHistory({
    required String businessId,
    required RoomBedHistoryModel entry,
  }) async {
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_historyKey(businessId))).toList()
      ..insert(0, entry.toCacheMap());
    await box.put(
      _historyKey(businessId),
      jsonEncode(list.take(250).toList()),
    );
  }

  Future<void> _appendActivity({
    required String businessId,
    required ActivityLogModel log,
  }) async {
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_activitiesKey(businessId))).toList()
      ..insert(0, log.toCacheMap());
    await box.put(
      _activitiesKey(businessId),
      jsonEncode(list.take(50).toList()),
    );
  }

  List<JsonMap> _readMapList(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<JsonMap>().toList();
      }
    }
    return const <JsonMap>[];
  }
}
