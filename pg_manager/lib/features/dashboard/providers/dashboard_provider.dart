import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/data/datasources/dashboard_local_datasource.dart';
import 'package:pg_manager/data/repositories/dashboard_repository_impl.dart';
import 'package:pg_manager/domain/entities/dashboard_summary.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/repositories/dashboard_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';

final dashboardLocalDataSourceProvider =
    Provider<DashboardLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return DashboardLocalDataSource(cacheService);
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final firebaseBootstrap = ref.watch(firebaseBootstrapServiceProvider);
  final localDataSource = ref.watch(dashboardLocalDataSourceProvider);
  return DashboardRepositoryImpl(
    firebaseBootstrap: firebaseBootstrap,
    localDataSource: localDataSource,
  );
});

final selectedPropertyIdProvider =
    NotifierProvider<SelectedPropertyNotifier, String?>(
  SelectedPropertyNotifier.new,
);

class SelectedPropertyNotifier extends Notifier<String?> {
  @override
  String? build() {
    final storage = ref.watch(localStorageServiceProvider);
    final saved = storage.getString(StorageKeys.selectedPropertyId);
    if (saved == null || saved.trim().isEmpty || saved == 'all') {
      return null;
    }
    return saved;
  }

  Future<void> selectProperty(String? propertyId) async {
    final normalized =
        (propertyId == null || propertyId.trim().isEmpty || propertyId == 'all')
            ? null
            : propertyId;
    state = normalized;
    final storage = ref.read(localStorageServiceProvider);
    if (normalized == null) {
      await storage.remove(StorageKeys.selectedPropertyId);
    } else {
      await storage.setString(StorageKeys.selectedPropertyId, normalized);
    }
  }
}

final accessiblePropertiesProvider =
    FutureProvider<List<PgProperty>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PgProperty>[];

  final repository = ref.watch(dashboardRepositoryProvider);
  final result = await repository.getAccessibleProperties(user: user);
  return result.when(
    success: (list) => list,
    failure: (failure) => throw Exception(failure.message),
  );
});

final selectedPropertyProvider = Provider<PgProperty?>((ref) {
  final selectedId = ref.watch(selectedPropertyIdProvider);
  if (selectedId == null) return null;

  final properties =
      ref.watch(accessiblePropertiesProvider).valueOrNull ?? const [];
  for (final prop in properties) {
    if (prop.id == selectedId) return prop;
  }
  return null;
});

final dashboardSummaryProvider =
    FutureProvider<DashboardSummary>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const DashboardSummary.empty();

  final properties = await ref.watch(accessiblePropertiesProvider.future);
  final rawSelectedId = ref.watch(selectedPropertyIdProvider);
  final effectiveSelectedId = (rawSelectedId != null &&
          properties.any((p) => p.id == rawSelectedId))
      ? rawSelectedId
      : null;

  final repository = ref.watch(dashboardRepositoryProvider);
  final result = await repository.getDashboardSummary(
    user: user,
    accessibleProperties: properties,
    selectedPropertyId: effectiveSelectedId,
  );

  return result.when(
    success: (summary) => summary,
    failure: (failure) => throw Exception(failure.message),
  );
});
