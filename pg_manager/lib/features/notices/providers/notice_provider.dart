import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/datasources/operations_local_datasource.dart';
import 'package:pg_manager/data/repositories/operations_repository_impl.dart';
import 'package:pg_manager/domain/entities/pg_notice.dart';
import 'package:pg_manager/domain/repositories/operations_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';

final operationsLocalDataSourceProvider =
    Provider<OperationsLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return OperationsLocalDataSource(cacheService);
});

final operationsRepositoryProvider = Provider<OperationsRepository>((ref) {
  final localDataSource = ref.watch(operationsLocalDataSourceProvider);
  return OperationsRepositoryImpl(localDataSource: localDataSource);
});

final noticesProvider = FutureProvider<List<PgNotice>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PgNotice>[];

  final propertyId = ref.watch(selectedPropertyIdProvider);
  final repository = ref.watch(operationsRepositoryProvider);
  final result = await repository.getNotices(
    user: user,
    propertyId: propertyId,
  );

  return result.when(
    success: (items) => items,
    failure: (failure) => throw Exception(failure.message),
  );
});

final noticeMutationControllerProvider =
    Provider<NoticeMutationController>((ref) {
  return NoticeMutationController(ref);
});

class NoticeMutationController {
  NoticeMutationController(this._ref);

  final Ref _ref;

  Future<Failure?> saveNotice(PgNotice notice) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(operationsRepositoryProvider);
    final result = await repository.saveNotice(user: user, notice: notice);
    return result.when(
      success: (_) {
        _ref.invalidate(noticesProvider);
        return null;
      },
      failure: (failure) => failure,
    );
  }

  Future<Failure?> deleteNotice(String noticeId) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      return const AuthFailure(message: 'Session expired.');
    }

    final repository = _ref.read(operationsRepositoryProvider);
    final result = await repository.deleteNotice(
      user: user,
      noticeId: noticeId,
    );
    return result.when(
      success: (_) {
        _ref.invalidate(noticesProvider);
        return null;
      },
      failure: (failure) => failure,
    );
  }
}
