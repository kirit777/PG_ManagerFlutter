import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/datasources/location_local_datasource.dart';
import 'package:pg_manager/data/repositories/location_repository_impl.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/property_occupancy_stats.dart';
import 'package:pg_manager/domain/repositories/location_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';

final locationLocalDataSourceProvider =
    Provider<LocationLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return LocationLocalDataSource(cacheService);
});

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  final firebaseBootstrap = ref.watch(firebaseBootstrapServiceProvider);
  final localDataSource = ref.watch(locationLocalDataSourceProvider);
  return LocationRepositoryImpl(
    firebaseBootstrap: firebaseBootstrap,
    localDataSource: localDataSource,
  );
});

final locationSearchQueryProvider = StateProvider<String>((ref) => '');

final locationsWithStatsProvider =
    FutureProvider<List<PropertyOccupancyStats>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PropertyOccupancyStats>[];

  final repository = ref.watch(locationRepositoryProvider);
  final result = await repository.getLocationsWithStats(user: user);
  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final filteredLocationsProvider =
    Provider<AsyncValue<List<PropertyOccupancyStats>>>((ref) {
  final locationsAsync = ref.watch(locationsWithStatsProvider);
  final query = ref.watch(locationSearchQueryProvider).trim().toLowerCase();

  return locationsAsync.whenData((items) {
    if (query.isEmpty) return items;
    return items.where((item) {
      final prop = item.property;
      return prop.name.toLowerCase().contains(query) ||
          prop.address.toLowerCase().contains(query) ||
          prop.city.toLowerCase().contains(query) ||
          prop.state.toLowerCase().contains(query) ||
          prop.postalCode.toLowerCase().contains(query);
    }).toList();
  });
});

final locationStatsByIdProvider =
    Provider.family<PropertyOccupancyStats?, String>((ref, propertyId) {
  final items = ref.watch(locationsWithStatsProvider).valueOrNull ?? const [];
  for (final item in items) {
    if (item.property.id == propertyId) return item;
  }
  return null;
});

final locationMutationControllerProvider =
    Provider<LocationMutationController>((ref) {
  return LocationMutationController(ref);
});

class LocationMutationController {
  LocationMutationController(this._ref);

  final Ref _ref;

  Future<Failure?> saveLocation({
    required PgProperty property,
    String? localImagePath,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(locationRepositoryProvider);
    final result = await repository.saveLocation(
      user: user,
      property: property,
      localImagePath: localImagePath,
    );

    return result.when(
      success: (_) {
        _syncProviders();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> archiveOrDeleteLocation({
    required String propertyId,
    required bool permanentDelete,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(locationRepositoryProvider);
    final result = await repository.archiveOrDeleteLocation(
      user: user,
      propertyId: propertyId,
      permanentDelete: permanentDelete,
    );

    return result.when(
      success: (_) async {
        final selectedId = _ref.read(selectedPropertyIdProvider);
        if (selectedId == propertyId) {
          await _ref
              .read(selectedPropertyIdProvider.notifier)
              .selectProperty(null);
        }
        _syncProviders();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  void _syncProviders() {
    _ref.invalidate(locationsWithStatsProvider);
    _ref.invalidate(accessiblePropertiesProvider);
    _ref.invalidate(dashboardSummaryProvider);
  }
}
