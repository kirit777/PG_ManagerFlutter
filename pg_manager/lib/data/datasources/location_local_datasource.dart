import 'dart:convert';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/property_occupancy_stats.dart';
import 'package:uuid/uuid.dart';

typedef JsonMap = Map<String, dynamic>;

class LocationLocalDataSource {
  LocationLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;
  final Uuid _uuid = const Uuid();

  static String _propertiesKey(String businessId) => 'properties_$businessId';
  static String _roomsKey(String businessId) => 'rooms_$businessId';
  static String _bedsKey(String businessId) => 'beds_$businessId';
  static String _activitiesKey(String businessId) => 'activities_$businessId';

  Future<List<PropertyOccupancyStats>> getLocationsWithStats({
    required AppUser user,
  }) async {
    await _cacheService.initialize();
    final propBox = _cacheService.box(StorageKeys.propertiesBox);
    final dashBox = _cacheService.box(StorageKeys.dashboardBox);

    final rawProps = _readMapList(propBox.get(_propertiesKey(user.businessId)));
    final properties = rawProps
        .map((m) => PgPropertyModel.fromMap(m))
        .where((p) => !p.isArchived && user.canAccessProperty(p.id))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final rawRooms = _readMapList(dashBox.get(_roomsKey(user.businessId)))
        .where((r) => r['isArchived'] != true);
    final rawBeds = _readMapList(dashBox.get(_bedsKey(user.businessId)));

    final roomCounts = <String, int>{};
    for (final room in rawRooms) {
      final propId = room['propertyId']?.toString() ?? '';
      if (propId.isNotEmpty) {
        roomCounts[propId] = (roomCounts[propId] ?? 0) + 1;
      }
    }

    final totalBedsCounts = <String, int>{};
    final occupiedBedsCounts = <String, int>{};
    for (final bed in rawBeds) {
      final propId = bed['propertyId']?.toString() ?? '';
      if (propId.isEmpty) continue;
      totalBedsCounts[propId] = (totalBedsCounts[propId] ?? 0) + 1;
      if (bed['status']?.toString() == 'occupied') {
        occupiedBedsCounts[propId] = (occupiedBedsCounts[propId] ?? 0) + 1;
      }
    }

    return properties.map((prop) {
      return PropertyOccupancyStats(
        property: prop,
        totalRooms: roomCounts[prop.id] ?? 0,
        totalBeds: totalBedsCounts[prop.id] ?? 0,
        occupiedBeds: occupiedBedsCounts[prop.id] ?? 0,
      );
    }).toList();
  }

  Future<PgPropertyModel> saveLocation({
    required AppUser user,
    required PgProperty property,
    String? localImagePath,
  }) async {
    await _cacheService.initialize();
    final propBox = _cacheService.box(StorageKeys.propertiesBox);
    final existing = _readMapList(propBox.get(_propertiesKey(user.businessId)))
        .map((m) => PgPropertyModel.fromMap(m))
        .toList();

    final isNew = property.id.trim().isEmpty;
    final now = DateTime.now();
    final propertyId = isNew ? 'prop_${_uuid.v4()}' : property.id;
    final resolvedImage =
        (localImagePath != null && localImagePath.trim().isNotEmpty)
            ? localImagePath.trim()
            : property.imageUrl;

    final model = PgPropertyModel(
      id: propertyId,
      businessId: user.businessId,
      name: property.name.trim(),
      address: property.address.trim(),
      city: property.city.trim(),
      state: property.state.trim(),
      postalCode: property.postalCode.trim(),
      contactNumber: property.contactNumber.trim(),
      totalFloors: property.totalFloors,
      pgCategory: property.pgCategory,
      imageUrl: resolvedImage,
      latitude: property.latitude,
      longitude: property.longitude,
      description: property.description?.trim(),
      openingDate: property.openingDate,
      billingDayOfMonth: property.billingDayOfMonth,
      gracePeriodDays: property.gracePeriodDays,
      lateFeeAmount: property.lateFeeAmount,
      noticePeriodDays: property.noticePeriodDays,
      isArchived: false,
      createdAt: isNew ? now : property.createdAt,
      updatedAt: now,
    );

    final updatedList = <PgPropertyModel>[];
    var replaced = false;
    for (final item in existing) {
      if (item.id == propertyId) {
        updatedList.add(model);
        replaced = true;
      } else {
        updatedList.add(item);
      }
    }
    if (!replaced) {
      updatedList.add(model);
    }

    await propBox.put(
      _propertiesKey(user.businessId),
      jsonEncode(updatedList.map((e) => e.toCacheMap()).toList()),
    );

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: propertyId,
        propertyName: model.name,
        type: ActivityType.locationUpdated,
        title: isNew
            ? 'New PG added: ${model.name}'
            : 'PG updated: ${model.name}',
        subtitle: model.shortLocation,
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return model;
  }

  Future<void> upsertCachedProperty({
    required String businessId,
    required PgPropertyModel property,
  }) async {
    await _cacheService.initialize();
    final propBox = _cacheService.box(StorageKeys.propertiesBox);
    final existing = _readMapList(propBox.get(_propertiesKey(businessId)))
        .map((m) => PgPropertyModel.fromMap(m))
        .toList();

    final updated = <PgPropertyModel>[];
    var replaced = false;
    for (final item in existing) {
      if (item.id == property.id) {
        updated.add(property);
        replaced = true;
      } else {
        updated.add(item);
      }
    }
    if (!replaced) {
      updated.add(property);
    }

    await propBox.put(
      _propertiesKey(businessId),
      jsonEncode(updated.map((e) => e.toCacheMap()).toList()),
    );
  }

  Future<void> archiveOrDeleteLocation({
    required AppUser user,
    required String propertyId,
    required bool permanentDelete,
  }) async {
    await _cacheService.initialize();
    final dashBox = _cacheService.box(StorageKeys.dashboardBox);
    final beds = _readMapList(dashBox.get(_bedsKey(user.businessId)));

    final hasOccupiedBed = beds.any(
      (b) =>
          b['propertyId']?.toString() == propertyId &&
          b['status']?.toString() == 'occupied',
    );

    if (hasOccupiedBed) {
      throw const ValidationException(
        'Cannot remove a PG location that still has occupied beds. Check out or transfer active tenants first.',
        code: 'property-has-active-tenants',
      );
    }

    final propBox = _cacheService.box(StorageKeys.propertiesBox);
    final existing = _readMapList(propBox.get(_propertiesKey(user.businessId)))
        .map((m) => PgPropertyModel.fromMap(m))
        .toList();

    String propName = 'PG Location';
    final now = DateTime.now();
    final updated = <PgPropertyModel>[];

    for (final item in existing) {
      if (item.id == propertyId) {
        propName = item.name;
        if (!permanentDelete) {
          updated.add(
            PgPropertyModel.fromEntity(
              item.copyWith(isArchived: true, updatedAt: now),
            ),
          );
        }
      } else {
        updated.add(item);
      }
    }

    await propBox.put(
      _propertiesKey(user.businessId),
      jsonEncode(updated.map((e) => e.toCacheMap()).toList()),
    );

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: propertyId,
        propertyName: propName,
        type: ActivityType.locationUpdated,
        title: permanentDelete
            ? 'PG deleted: $propName'
            : 'PG archived: $propName',
        subtitle: 'Building status updated',
        actorName: user.fullName,
        createdAt: now,
      ),
    );
  }

  Future<void> _appendActivity({
    required String businessId,
    required ActivityLogModel log,
  }) async {
    final dashBox = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(dashBox.get(_activitiesKey(businessId))).toList()
      ..insert(0, log.toCacheMap());
    await dashBox.put(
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
