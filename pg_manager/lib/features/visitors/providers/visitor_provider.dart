import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/domain/entities/pg_visitor.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/notices/providers/notice_provider.dart';

enum VisitorListFilter {
  inside('Inside PG'),
  checkedOut('Checked Out'),
  all('All');

  const VisitorListFilter(this.label);
  final String label;
}

final visitorListFilterProvider =
    StateProvider<VisitorListFilter>((ref) => VisitorListFilter.inside);

final visitorsProvider = FutureProvider<List<PgVisitor>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PgVisitor>[];

  final propertyId = ref.watch(selectedPropertyIdProvider);
  final repository = ref.watch(operationsRepositoryProvider);
  final result = await repository.getVisitors(
    user: user,
    propertyId: propertyId,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final filteredVisitorsProvider =
    Provider<AsyncValue<List<PgVisitor>>>((ref) {
  final visitorsAsync = ref.watch(visitorsProvider);
  final filter = ref.watch(visitorListFilterProvider);

  return visitorsAsync.whenData((items) {
    return switch (filter) {
      VisitorListFilter.inside => items.where((v) => v.isInside).toList(),
      VisitorListFilter.checkedOut => items.where((v) => !v.isInside).toList(),
      VisitorListFilter.all => items,
    };
  });
});

final visitorMutationControllerProvider =
    Provider<VisitorMutationController>((ref) {
  return VisitorMutationController(ref);
});

class VisitorMutationController {
  VisitorMutationController(this._ref);

  final Ref _ref;

  Future<Failure?> logVisitorEntry(PgVisitor visitor) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(operationsRepositoryProvider);
    final result = await repository.logVisitorEntry(
      user: user,
      visitor: visitor,
    );
    return result.when(
      success: (_) {
        _ref.invalidate(visitorsProvider);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> markVisitorCheckOut(String visitorId) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(operationsRepositoryProvider);
    final result = await repository.markVisitorCheckOut(
      user: user,
      visitorId: visitorId,
    );
    return result.when(
      success: (_) {
        _ref.invalidate(visitorsProvider);
        return null;
      },
      failure: (failure) => failure,
    );
  }
}
