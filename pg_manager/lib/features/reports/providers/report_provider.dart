import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/datasources/report_local_datasource.dart';
import 'package:pg_manager/data/repositories/report_repository_impl.dart';
import 'package:pg_manager/domain/entities/report_analytics.dart';
import 'package:pg_manager/domain/repositories/report_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';

final reportLocalDataSourceProvider = Provider<ReportLocalDataSource>((ref) {
  final cacheService = ref.watch(hiveCacheServiceProvider);
  return ReportLocalDataSource(cacheService);
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final localDataSource = ref.watch(reportLocalDataSourceProvider);
  return ReportRepositoryImpl(localDataSource: localDataSource);
});

final selectedReportPeriodProvider =
    StateProvider<ReportPeriod>((ref) => ReportPeriod.lastThreeMonths);

final reportAnalyticsProvider =
    FutureProvider<ReportAnalyticsSummary>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const ReportAnalyticsSummary.empty();

  final period = ref.watch(selectedReportPeriodProvider);
  final propertyId = ref.watch(selectedPropertyIdProvider);
  final repository = ref.watch(reportRepositoryProvider);

  final result = await repository.getAnalyticsSummary(
    user: user,
    period: period,
    propertyId: propertyId,
  );

  return result.when(
    success: (summary) => summary,
    failure: (failure) => throw Exception(failure.message),
  );
});
