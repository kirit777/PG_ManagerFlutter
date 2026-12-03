import 'dart:convert';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_expense_model.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';
import 'package:uuid/uuid.dart';

class ExpenseLocalDataSource {
  ExpenseLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;
  final Uuid _uuid = const Uuid();

  static String _expensesKey(String businessId) => 'expenses_$businessId';
  static String _activitiesKey(String businessId) => 'activities_$businessId';

  Future<List<PgExpenseModel>> getExpenses({
    required AppUser user,
    String? propertyId,
    String? monthKey,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    return _readMapList(box.get(_expensesKey(user.businessId)))
        .map((m) => PgExpenseModel.fromMap(m))
        .where((e) => !e.isArchived && user.canAccessProperty(e.propertyId))
        .where((e) => propertyId == null || e.propertyId == propertyId)
        .where((e) => monthKey == null || e.monthKey == monthKey)
        .toList()
      ..sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
  }

  Future<PgExpenseModel> saveExpense({
    required AppUser user,
    required PgExpense expense,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_expensesKey(user.businessId)))
        .map((m) => PgExpenseModel.fromMap(m))
        .toList();

    final isNew = expense.id.trim().isEmpty;
    final now = DateTime.now();
    final expenseId = isNew ? 'exp_${_uuid.v4()}' : expense.id;
    final resolvedMonthKey = PgExpense.monthKeyFromDate(expense.expenseDate);

    final model = PgExpenseModel(
      id: expenseId,
      businessId: user.businessId,
      propertyId: expense.propertyId,
      propertyName: expense.propertyName,
      category: expense.category,
      title: expense.title.trim(),
      amount: expense.amount,
      expenseDate: expense.expenseDate,
      monthKey: resolvedMonthKey,
      paymentMethod: expense.paymentMethod,
      vendorName: expense.vendorName?.trim().isEmpty == true
          ? null
          : expense.vendorName?.trim(),
      referenceNumber: expense.referenceNumber?.trim().isEmpty == true
          ? null
          : expense.referenceNumber?.trim(),
      receiptPath: expense.receiptPath,
      notes: expense.notes?.trim().isEmpty == true
          ? null
          : expense.notes?.trim(),
      recordedBy: user.fullName,
      isArchived: false,
      createdAt: isNew ? now : expense.createdAt,
      updatedAt: now,
    );

    final updated = <PgExpenseModel>[];
    var replaced = false;
    for (final existing in list) {
      if (existing.id == expenseId) {
        updated.add(model);
        replaced = true;
      } else {
        updated.add(existing);
      }
    }
    if (!replaced) {
      updated.insert(0, model);
    }

    await box.put(
      _expensesKey(user.businessId),
      jsonEncode(updated.map((e) => e.toCacheMap()).toList()),
    );

    if (isNew) {
      await _appendActivity(
        businessId: user.businessId,
        log: ActivityLogModel(
          id: 'act_${_uuid.v4()}',
          businessId: user.businessId,
          propertyId: model.propertyId,
          propertyName: model.propertyName,
          type: ActivityType.expenseAdded,
          title: 'Expense: ${model.title}',
          subtitle: '${model.propertyName} • ${model.category.label}',
          amount: model.amount,
          actorName: user.fullName,
          createdAt: now,
        ),
      );
    }

    return model;
  }

  Future<void> deleteOrArchiveExpense({
    required AppUser user,
    required String expenseId,
    required bool permanentDelete,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_expensesKey(user.businessId)))
        .map((m) => PgExpenseModel.fromMap(m))
        .toList();

    final now = DateTime.now();
    final updated = <PgExpenseModel>[];
    for (final item in list) {
      if (item.id == expenseId) {
        if (!permanentDelete) {
          updated.add(
            PgExpenseModel.fromEntity(
              item.copyWith(isArchived: true, updatedAt: now),
            ),
          );
        }
      } else {
        updated.add(item);
      }
    }

    await box.put(
      _expensesKey(user.businessId),
      jsonEncode(updated.map((e) => e.toCacheMap()).toList()),
    );
  }

  Future<void> _appendActivity({
    required String businessId,
    required ActivityLogModel log,
  }) async {
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list =
        List<JsonMap>.from(_readMapList(box.get(_activitiesKey(businessId))))
          ..insert(0, log.toCacheMap());
    await box.put(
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
    return <JsonMap>[];
  }
}
