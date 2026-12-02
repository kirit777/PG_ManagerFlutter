import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/datasources/room_local_datasource.dart';
import 'package:pg_manager/data/repositories/room_repository_impl.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/room_bed_history.dart';
import 'package:pg_manager/domain/repositories/room_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/locations/providers/location_provider.dart';

enum RoomsViewTab {
  rooms('Rooms'),
  beds('Beds'),
  types('Types');

  const RoomsViewTab(this.label);
  final String label;
}

final roomLocalDataSourceProvider = Provider<RoomLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return RoomLocalDataSource(cacheService);
});

final roomRepositoryProvider = Provider<RoomRepository>((ref) {
  final localDataSource = ref.watch(roomLocalDataSourceProvider);
  return RoomRepositoryImpl(localDataSource: localDataSource);
});

final roomsViewTabProvider =
    StateProvider<RoomsViewTab>((ref) => RoomsViewTab.rooms);

final roomOccupancyFilterProvider =
    StateProvider<RoomOccupancyFilter>((ref) => RoomOccupancyFilter.all);

final roomsWithBedsProvider = FutureProvider<List<RoomWithBeds>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <RoomWithBeds>[];

  final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
  final repository = ref.watch(roomRepositoryProvider);
  final result = await repository.getRoomsWithBeds(
    user: user,
    propertyId: selectedPropertyId,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final filteredRoomsProvider =
    Provider<AsyncValue<List<RoomWithBeds>>>((ref) {
  final roomsAsync = ref.watch(roomsWithBedsProvider);
  final filter = ref.watch(roomOccupancyFilterProvider);

  return roomsAsync.whenData((items) {
    return switch (filter) {
      RoomOccupancyFilter.all => items,
      RoomOccupancyFilter.occupied =>
        items.where((r) => r.occupiedBeds > 0).toList(),
      RoomOccupancyFilter.available =>
        items.where((r) => r.hasAvailableBed).toList(),
    };
  });
});

final roomWithBedsByIdProvider =
    Provider.family<RoomWithBeds?, String>((ref, roomId) {
  final items = ref.watch(roomsWithBedsProvider).valueOrNull ?? const [];
  for (final item in items) {
    if (item.room.id == roomId) return item;
  }
  return null;
});

final roomHistoryProvider =
    FutureProvider.family<List<RoomBedHistory>, String>((ref, roomId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <RoomBedHistory>[];

  final repository = ref.watch(roomRepositoryProvider);
  final result = await repository.getRoomHistory(user: user, roomId: roomId);
  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final roomMutationControllerProvider =
    Provider<RoomMutationController>((ref) {
  return RoomMutationController(ref);
});

class RoomMutationController {
  RoomMutationController(this._ref);

  final Ref _ref;

  String _resolvePropertyName(String propertyId) {
    final properties =
        _ref.read(accessiblePropertiesProvider).valueOrNull ?? const [];
    for (final p in properties) {
      if (p.id == propertyId) return p.name;
    }
    return 'PG Location';
  }

  Future<Failure?> saveRoom({
    required PgRoom room,
    String? localImagePath,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(roomRepositoryProvider);
    final result = await repository.saveRoom(
      user: user,
      room: room,
      propertyName: _resolvePropertyName(room.propertyId),
      localImagePath: localImagePath,
    );

    return result.when(
      success: (_) {
        _syncAll();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> archiveOrDeleteRoom({
    required String roomId,
    required String propertyId,
    required bool permanentDelete,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(roomRepositoryProvider);
    final result = await repository.archiveOrDeleteRoom(
      user: user,
      roomId: roomId,
      propertyName: _resolvePropertyName(propertyId),
      permanentDelete: permanentDelete,
    );

    return result.when(
      success: (_) {
        _syncAll();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> addBedToRoom({
    required String roomId,
    required String propertyId,
    String? customBedNumber,
    double? customMonthlyRent,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(roomRepositoryProvider);
    final result = await repository.addBedToRoom(
      user: user,
      roomId: roomId,
      propertyName: _resolvePropertyName(propertyId),
      customBedNumber: customBedNumber,
      customMonthlyRent: customMonthlyRent,
    );

    return result.when(
      success: (_) {
        _syncAll();
        _ref.invalidate(roomHistoryProvider(roomId));
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> removeBedSafely({
    required String bedId,
    required String roomId,
    required String propertyId,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(roomRepositoryProvider);
    final result = await repository.removeBedSafely(
      user: user,
      bedId: bedId,
      propertyName: _resolvePropertyName(propertyId),
    );

    return result.when(
      success: (_) {
        _syncAll();
        _ref.invalidate(roomHistoryProvider(roomId));
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> updateBedDetails({
    required String bedId,
    required String roomId,
    required String propertyId,
    required double monthlyRent,
    required BedStatus status,
    String? notes,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(roomRepositoryProvider);
    final result = await repository.updateBedDetails(
      user: user,
      bedId: bedId,
      monthlyRent: monthlyRent,
      status: status,
      propertyName: _resolvePropertyName(propertyId),
      notes: notes,
    );

    return result.when(
      success: (_) {
        _syncAll();
        _ref.invalidate(roomHistoryProvider(roomId));
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> assignTenantToBed({
    required String bedId,
    required String roomId,
    required String propertyId,
    required String tenantName,
    String? tenantId,
    String? tenantPhone,
    double? agreedMonthlyRent,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(roomRepositoryProvider);
    final result = await repository.assignTenantToBed(
      user: user,
      bedId: bedId,
      tenantId: tenantId ?? '',
      tenantName: tenantName,
      propertyName: _resolvePropertyName(propertyId),
      tenantPhone: tenantPhone,
      agreedMonthlyRent: agreedMonthlyRent,
    );

    return result.when(
      success: (_) {
        _syncAll();
        _ref.invalidate(roomHistoryProvider(roomId));
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> transferTenantBetweenBeds({
    required String sourceBedId,
    required String sourceRoomId,
    required String targetBedId,
    required String targetRoomId,
    required String propertyId,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(roomRepositoryProvider);
    final result = await repository.transferTenantBetweenBeds(
      user: user,
      sourceBedId: sourceBedId,
      targetBedId: targetBedId,
      propertyName: _resolvePropertyName(propertyId),
    );

    return result.when(
      success: (_) {
        _syncAll();
        _ref.invalidate(roomHistoryProvider(sourceRoomId));
        _ref.invalidate(roomHistoryProvider(targetRoomId));
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> vacateBed({
    required String bedId,
    required String roomId,
    required String propertyId,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(roomRepositoryProvider);
    final result = await repository.vacateBed(
      user: user,
      bedId: bedId,
      propertyName: _resolvePropertyName(propertyId),
    );

    return result.when(
      success: (_) {
        _syncAll();
        _ref.invalidate(roomHistoryProvider(roomId));
        return null;
      },
      failure: (failure) => failure,
    );
  }

  void _syncAll() {
    _ref.invalidate(roomsWithBedsProvider);
    _ref.invalidate(locationsWithStatsProvider);
    _ref.invalidate(dashboardSummaryProvider);
  }
}
