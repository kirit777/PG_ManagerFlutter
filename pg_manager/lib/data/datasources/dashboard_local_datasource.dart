import 'dart:convert';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/dashboard_summary.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';

typedef JsonMap = Map<String, dynamic>;

class DashboardLocalDataSource {
  DashboardLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;

  static String _propertiesKey(String businessId) => 'properties_$businessId';
  static String _roomsKey(String businessId) => 'rooms_$businessId';
  static String _bedsKey(String businessId) => 'beds_$businessId';
  static String _rentKey(String businessId) => 'rent_records_$businessId';
  static String _expensesKey(String businessId) => 'expenses_$businessId';
  static String _complaintsKey(String businessId) => 'complaints_$businessId';
  static String _activitiesKey(String businessId) => 'activities_$businessId';

  Future<void> cacheProperties({
    required String businessId,
    required List<PgPropertyModel> properties,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.propertiesBox);
    final encoded = jsonEncode(properties.map((e) => e.toCacheMap()).toList());
    await box.put(_propertiesKey(businessId), encoded);
  }

  Future<List<PgPropertyModel>> getCachedProperties({
    required AppUser user,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.propertiesBox);
    final list = _readMapList(box.get(_propertiesKey(user.businessId)));
    return list
        .map((m) => PgPropertyModel.fromMap(m))
        .where((prop) => !prop.isArchived && user.canAccessProperty(prop.id))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<void> cacheDashboardSummary({
    required String businessId,
    required String? propertyId,
    required DashboardSummary summary,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final key = 'summary_${businessId}_${propertyId ?? 'all'}';
    final payload = <String, dynamic>{
      'totalLocations': summary.totalLocations,
      'totalRooms': summary.totalRooms,
      'totalBeds': summary.totalBeds,
      'occupiedBeds': summary.occupiedBeds,
      'availableBeds': summary.availableBeds,
      'monthlyCollection': summary.monthlyCollection,
      'pendingDues': summary.pendingDues,
      'monthlyExpenses': summary.monthlyExpenses,
      'openComplaints': summary.openComplaints,
      'unreadNotifications': summary.unreadNotifications,
      'recentActivities': summary.recentActivities
          .map((e) => ActivityLogModel.fromEntity(e).toCacheMap())
          .toList(),
    };
    await box.put(key, jsonEncode(payload));
  }

  Future<DashboardSummary> computeLocalDashboardSummary({
    required AppUser user,
    required List<PgProperty> accessibleProperties,
    String? selectedPropertyId,
  }) async {
    await _cacheService.initialize();
    final allowedIds = accessibleProperties.map((p) => p.id).toSet();
    if (allowedIds.isEmpty) {
      return const DashboardSummary.empty();
    }

    final targetIds = (selectedPropertyId != null &&
            selectedPropertyId.isNotEmpty &&
            allowedIds.contains(selectedPropertyId))
        ? <String>{selectedPropertyId}
        : allowedIds;

    final box = _cacheService.box(StorageKeys.dashboardBox);
    final now = DateTime.now();
    final currentMonthKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final rooms = _readMapList(box.get(_roomsKey(user.businessId))).where(
      (r) =>
          r['isArchived'] != true &&
          targetIds.contains(r['propertyId']?.toString()),
    );

    final beds = _readMapList(box.get(_bedsKey(user.businessId))).where(
      (b) => targetIds.contains(b['propertyId']?.toString()),
    );

    final rents = _readMapList(box.get(_rentKey(user.businessId))).where(
      (r) => targetIds.contains(r['propertyId']?.toString()),
    );

    final expenses = _readMapList(box.get(_expensesKey(user.businessId))).where(
      (e) =>
          e['isArchived'] != true &&
          targetIds.contains(e['propertyId']?.toString()),
    );

    final complaints =
        _readMapList(box.get(_complaintsKey(user.businessId))).where(
      (c) => targetIds.contains(c['propertyId']?.toString()),
    );

    final totalRooms = rooms.length;
    final totalBeds = beds.length;
    final occupiedBeds =
        beds.where((b) => b['status']?.toString() == 'occupied').length;
    final availableBeds =
        beds.where((b) => b['status']?.toString() == 'available').length;

    double monthlyCollection = 0;
    double pendingDues = 0;
    for (final r in rents) {
      final billingMonth = r['billingMonth']?.toString() ?? '';
      final paid = (r['paidAmount'] as num?)?.toDouble() ?? 0.0;
      final due = (r['dueAmount'] as num?)?.toDouble() ?? 0.0;
      if (billingMonth == currentMonthKey) {
        monthlyCollection += paid;
      }
      if (due > 0) {
        pendingDues += due;
      }
    }

    double monthlyExpenses = 0;
    for (final e in expenses) {
      final monthKey = e['monthKey']?.toString() ?? '';
      final amount = (e['amount'] as num?)?.toDouble() ?? 0.0;
      if (monthKey == currentMonthKey) {
        monthlyExpenses += amount;
      }
    }

    final openComplaints = complaints.where((c) {
      final status = c['status']?.toString() ?? '';
      return status == 'open' ||
          status == 'assigned' ||
          status == 'in_progress' ||
          status == 'on_hold';
    }).length;

    final activities = _readMapList(box.get(_activitiesKey(user.businessId)))
        .map((m) => ActivityLogModel.fromMap(m))
        .where((item) => targetIds.contains(item.propertyId))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return DashboardSummary(
      totalLocations: targetIds.length,
      totalRooms: totalRooms,
      totalBeds: totalBeds,
      occupiedBeds: occupiedBeds,
      availableBeds: availableBeds,
      monthlyCollection: monthlyCollection,
      pendingDues: pendingDues,
      monthlyExpenses: monthlyExpenses,
      openComplaints: openComplaints,
      unreadNotifications: 0,
      recentActivities: activities.take(10).toList(),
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
