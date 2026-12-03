import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/datasources/complaint_local_datasource.dart';
import 'package:pg_manager/data/repositories/complaint_repository_impl.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';
import 'package:pg_manager/domain/repositories/complaint_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';

enum ComplaintListTab {
  open('Open'),
  inProgress('In Progress'),
  resolved('Resolved'),
  all('All');

  const ComplaintListTab(this.label);
  final String label;
}

final complaintLocalDataSourceProvider =
    Provider<ComplaintLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return ComplaintLocalDataSource(cacheService);
});

final complaintRepositoryProvider = Provider<ComplaintRepository>((ref) {
  final localDataSource = ref.watch(complaintLocalDataSourceProvider);
  return ComplaintRepositoryImpl(localDataSource: localDataSource);
});

final complaintListTabProvider =
    StateProvider<ComplaintListTab>((ref) => ComplaintListTab.open);

final complaintSearchQueryProvider = StateProvider<String>((ref) => '');

final complaintsProvider = FutureProvider<List<PgComplaint>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PgComplaint>[];

  final propertyId = ref.watch(selectedPropertyIdProvider);
  final repository = ref.watch(complaintRepositoryProvider);

  final result = await repository.getComplaints(
    user: user,
    propertyId: propertyId,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final filteredComplaintsProvider =
    Provider<AsyncValue<List<PgComplaint>>>((ref) {
  final complaintsAsync = ref.watch(complaintsProvider);
  final activeTab = ref.watch(complaintListTabProvider);
  final query = ref.watch(complaintSearchQueryProvider).trim().toLowerCase();

  return complaintsAsync.whenData((items) {
    return items.where((c) {
      final matchesTab = switch (activeTab) {
        ComplaintListTab.open => c.status == ComplaintStatus.open,
        ComplaintListTab.inProgress => c.status == ComplaintStatus.assigned ||
            c.status == ComplaintStatus.inProgress ||
            c.status == ComplaintStatus.onHold,
        ComplaintListTab.resolved => c.status == ComplaintStatus.resolved ||
            c.status == ComplaintStatus.cancelled,
        ComplaintListTab.all => true,
      };
      if (!matchesTab) return false;
      if (query.isEmpty) return true;

      return c.title.toLowerCase().contains(query) ||
          c.category.label.toLowerCase().contains(query) ||
          c.propertyName.toLowerCase().contains(query) ||
          (c.roomNumber?.toLowerCase().contains(query) ?? false) ||
          (c.tenantName?.toLowerCase().contains(query) ?? false);
    }).toList();
  });
});

final maintenanceSummaryProvider = Provider<MaintenanceOverviewSummary>((ref) {
  final items = ref.watch(complaintsProvider).valueOrNull ?? const [];
  if (items.isEmpty) return const MaintenanceOverviewSummary.empty();

  var openCount = 0;
  var inProgressCount = 0;
  var urgentCount = 0;
  var resolvedCount = 0;
  var totalRepairCost = 0.0;

  for (final c in items) {
    if (c.status == ComplaintStatus.open) {
      openCount += 1;
    } else if (c.status == ComplaintStatus.assigned ||
        c.status == ComplaintStatus.inProgress ||
        c.status == ComplaintStatus.onHold) {
      inProgressCount += 1;
    } else if (c.status == ComplaintStatus.resolved) {
      resolvedCount += 1;
    }
    if (c.status.isActiveTicket && c.priority == ComplaintPriority.urgent) {
      urgentCount += 1;
    }
    totalRepairCost += c.repairCost;
  }

  return MaintenanceOverviewSummary(
    openCount: openCount,
    inProgressCount: inProgressCount,
    urgentCount: urgentCount,
    resolvedCount: resolvedCount,
    totalRepairCost: totalRepairCost,
  );
});

final complaintByIdProvider =
    Provider.family<PgComplaint?, String>((ref, complaintId) {
  final items = ref.watch(complaintsProvider).valueOrNull ?? const [];
  for (final item in items) {
    if (item.id == complaintId) return item;
  }
  return null;
});

final complaintMutationControllerProvider =
    Provider<ComplaintMutationController>((ref) {
  return ComplaintMutationController(ref);
});

class ComplaintMutationController {
  ComplaintMutationController(this._ref);

  final Ref _ref;

  Future<Failure?> saveComplaint(PgComplaint complaint) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired. Please sign in.');
    }

    final repository = _ref.read(complaintRepositoryProvider);
    final result = await repository.saveComplaint(
      user: user,
      complaint: complaint,
    );

    return result.when(
      success: (_) {
        _syncAll();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> assignEmployee({
    required String complaintId,
    String? employeeId,
    required String employeeName,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(complaintRepositoryProvider);
    final result = await repository.assignEmployee(
      user: user,
      complaintId: complaintId,
      employeeId: employeeId,
      employeeName: employeeName,
    );

    return result.when(
      success: (_) {
        _syncAll();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> updateComplaintStatus({
    required String complaintId,
    required ComplaintStatus status,
    double? repairCost,
    String? resolutionDetails,
    String? note,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(complaintRepositoryProvider);
    final result = await repository.updateComplaintStatus(
      user: user,
      complaintId: complaintId,
      status: status,
      repairCost: repairCost,
      resolutionDetails: resolutionDetails,
      note: note,
    );

    return result.when(
      success: (_) {
        _syncAll();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> addRepairNote({
    required String complaintId,
    required String note,
    String? attachmentPath,
  }) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(complaintRepositoryProvider);
    final result = await repository.addRepairNote(
      user: user,
      complaintId: complaintId,
      note: note,
      attachmentPath: attachmentPath,
    );

    return result.when(
      success: (_) {
        _syncAll();
        return null;
      },
      failure: (failure) => failure,
    );
  }

  void _syncAll() {
    _ref.invalidate(complaintsProvider);
    _ref.invalidate(dashboardSummaryProvider);
  }
}
