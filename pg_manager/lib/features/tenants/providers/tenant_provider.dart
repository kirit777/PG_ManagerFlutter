import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/datasources/tenant_local_datasource.dart';
import 'package:pg_manager/data/repositories/tenant_repository_impl.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/repositories/tenant_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/locations/providers/location_provider.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';

enum TenantListFilter {
  all('All'),
  active('Active'),
  checkedOut('Checked Out');

  const TenantListFilter(this.label);
  final String label;
}

final tenantLocalDataSourceProvider = Provider<TenantLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return TenantLocalDataSource(cacheService);
});

final tenantRepositoryProvider = Provider<TenantRepository>((ref) {
  final localDataSource = ref.watch(tenantLocalDataSourceProvider);
  return TenantRepositoryImpl(localDataSource: localDataSource);
});

final tenantSearchQueryProvider = StateProvider<String>((ref) => '');

final tenantListFilterProvider =
    StateProvider<TenantListFilter>((ref) => TenantListFilter.all);

final tenantsProvider = FutureProvider<List<PgTenant>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PgTenant>[];

  final selectedPropertyId = ref.watch(selectedPropertyIdProvider);
  final repository = ref.watch(tenantRepositoryProvider);
  final result = await repository.getTenants(
    user: user,
    propertyId: selectedPropertyId,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final filteredTenantsProvider = Provider<AsyncValue<List<PgTenant>>>((ref) {
  final tenantsAsync = ref.watch(tenantsProvider);
  final filter = ref.watch(tenantListFilterProvider);
  final query = ref.watch(tenantSearchQueryProvider).trim().toLowerCase();

  return tenantsAsync.whenData((items) {
    return items.where((t) {
      final matchesStatus = switch (filter) {
        TenantListFilter.all => true,
        TenantListFilter.active => t.status == TenantStatus.active,
        TenantListFilter.checkedOut => t.status == TenantStatus.checkedOut,
      };
      if (!matchesStatus) return false;
      if (query.isEmpty) return true;

      return t.fullName.toLowerCase().contains(query) ||
          t.phone.toLowerCase().contains(query) ||
          t.roomNumber.toLowerCase().contains(query) ||
          t.propertyName.toLowerCase().contains(query);
    }).toList();
  });
});

final tenantByIdProvider = Provider.family<PgTenant?, String>((ref, tenantId) {
  final items = ref.watch(tenantsProvider).valueOrNull ?? const [];
  for (final item in items) {
    if (item.id == tenantId) return item;
  }
  return null;
});

final tenantDocumentsProvider =
    FutureProvider.family<List<TenantDocumentItem>, String>(
        (ref, tenantId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <TenantDocumentItem>[];

  final repository = ref.watch(tenantRepositoryProvider);
  final result = await repository.getTenantDocuments(
    user: user,
    tenantId: tenantId,
  );
  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final tenantPaymentsProvider =
    FutureProvider.family<List<TenantPaymentSummaryItem>, String>(
        (ref, tenantId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <TenantPaymentSummaryItem>[];

  final repository = ref.watch(tenantRepositoryProvider);
  final result = await repository.getTenantPayments(
    user: user,
    tenantId: tenantId,
  );
  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final tenantHistoryProvider =
    FutureProvider.family<List<TenantActivityEntry>, String>(
        (ref, tenantId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <TenantActivityEntry>[];

  final repository = ref.watch(tenantRepositoryProvider);
  final result = await repository.getTenantHistory(
    user: user,
    tenantId: tenantId,
  );
  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final tenantMutationControllerProvider =
    Provider<TenantMutationController>((ref) {
  return TenantMutationController(ref);
});

class TenantMutationController {
  TenantMutationController(this._ref);

  final Ref _ref;

  Future<Failure?> saveTenant({
    required PgTenant tenant,
    String? localPhotoPath,
    String? localIdDocumentPath,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(tenantRepositoryProvider);
    final result = await repository.saveTenant(
      user: user,
      tenant: tenant,
      localPhotoPath: localPhotoPath,
      localIdDocumentPath: localIdDocumentPath,
    );

    return result.when(
      success: (saved) {
        _syncAll(tenantId: saved.id);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> addTenantDocument({
    required String tenantId,
    required TenantDocumentCategory category,
    required String title,
    required String localFilePath,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(tenantRepositoryProvider);
    final result = await repository.addTenantDocument(
      user: user,
      tenantId: tenantId,
      category: category,
      title: title,
      localFilePath: localFilePath,
    );

    return result.when(
      success: (_) {
        _ref.invalidate(tenantDocumentsProvider(tenantId));
        _ref.invalidate(tenantHistoryProvider(tenantId));
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> updatePoliceVerification({
    required String tenantId,
    required PoliceVerificationStatus status,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(tenantRepositoryProvider);
    final result = await repository.updatePoliceVerification(
      user: user,
      tenantId: tenantId,
      status: status,
    );

    return result.when(
      success: (_) {
        _syncAll(tenantId: tenantId);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> transferTenantRoom({
    required String tenantId,
    required String targetPropertyId,
    required String targetPropertyName,
    required String targetRoomId,
    required String targetRoomNumber,
    required String targetBedId,
    required String targetBedNumber,
    required double newMonthlyRent,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(tenantRepositoryProvider);
    final result = await repository.transferTenantRoom(
      user: user,
      tenantId: tenantId,
      targetPropertyId: targetPropertyId,
      targetPropertyName: targetPropertyName,
      targetRoomId: targetRoomId,
      targetRoomNumber: targetRoomNumber,
      targetBedId: targetBedId,
      targetBedNumber: targetBedNumber,
      newMonthlyRent: newMonthlyRent,
    );

    return result.when(
      success: (_) {
        _syncAll(tenantId: tenantId);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> checkOutTenant({
    required String tenantId,
    required DateTime actualLeavingDate,
    required bool depositRefunded,
    String? checkoutNotes,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(tenantRepositoryProvider);
    final result = await repository.checkOutTenant(
      user: user,
      tenantId: tenantId,
      actualLeavingDate: actualLeavingDate,
      depositRefunded: depositRefunded,
      checkoutNotes: checkoutNotes,
    );

    return result.when(
      success: (_) {
        _syncAll(tenantId: tenantId);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  void _syncAll({String? tenantId}) {
    _ref.invalidate(tenantsProvider);
    if (tenantId != null) {
      _ref.invalidate(tenantDocumentsProvider(tenantId));
      _ref.invalidate(tenantPaymentsProvider(tenantId));
      _ref.invalidate(tenantHistoryProvider(tenantId));
    }
    _ref.invalidate(roomsWithBedsProvider);
    _ref.invalidate(locationsWithStatsProvider);
    _ref.invalidate(dashboardSummaryProvider);
  }
}
