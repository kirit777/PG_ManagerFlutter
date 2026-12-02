import 'dart:convert';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/data/models/pg_tenant_model.dart';
import 'package:pg_manager/data/models/rent_record_model.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:uuid/uuid.dart';

typedef JsonMap = Map<String, dynamic>;

class RentLocalDataSource {
  RentLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;
  final Uuid _uuid = const Uuid();

  static String _rentKey(String businessId) => 'rent_records_$businessId';
  static String _paymentsKey(String businessId) => 'payments_$businessId';
  static String _tenantsKey(String businessId) => 'tenants_$businessId';
  static String _propertiesKey(String businessId) => 'properties_$businessId';
  static String _tenantHistoryKey(String businessId) =>
      'tenant_history_$businessId';
  static String _activitiesKey(String businessId) => 'activities_$businessId';

  Future<List<RentRecordModel>> getRentRecords({
    required AppUser user,
    String? propertyId,
    String? billingMonth,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final now = DateTime.now();

    final rawList = _readMapList(box.get(_rentKey(user.businessId)))
        .map((m) => RentRecordModel.fromMap(m))
        .toList();

    var mutatedOverdue = false;
    for (var i = 0; i < rawList.length; i++) {
      final item = rawList[i];
      if (item.dueAmount > 0 &&
          item.status == RentStatus.pending &&
          now.isAfter(item.dueDate)) {
        rawList[i] = RentRecordModel.fromEntity(
          item.copyWith(status: RentStatus.overdue, updatedAt: now),
        );
        mutatedOverdue = true;
      }
    }

    if (mutatedOverdue) {
      await box.put(
        _rentKey(user.businessId),
        jsonEncode(rawList.map((e) => e.toCacheMap()).toList()),
      );
    }

    return rawList
        .where((r) => user.canAccessProperty(r.propertyId))
        .where((r) => propertyId == null || r.propertyId == propertyId)
        .where((r) => billingMonth == null || r.billingMonth == billingMonth)
        .toList()
      ..sort((a, b) => a.roomNumber.compareTo(b.roomNumber));
  }

  Future<List<PaymentTransactionModel>> getPaymentTransactions({
    required AppUser user,
    String? propertyId,
    String? tenantId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    return _readMapList(box.get(_paymentsKey(user.businessId)))
        .map((m) => PaymentTransactionModel.fromMap(m))
        .where((p) => user.canAccessProperty(p.propertyId))
        .where((p) => propertyId == null || p.propertyId == propertyId)
        .where((p) => tenantId == null || p.tenantId == tenantId)
        .toList()
      ..sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
  }

  Future<int> generateMonthlyRent({
    required AppUser user,
    required String billingMonth,
    String? propertyId,
  }) async {
    await _cacheService.initialize();
    final dashBox = _cacheService.box(StorageKeys.dashboardBox);
    final propBox = _cacheService.box(StorageKeys.propertiesBox);

    final activeTenants = _readMapList(dashBox.get(_tenantsKey(user.businessId)))
        .map((m) => PgTenantModel.fromMap(m))
        .where((t) => t.status == TenantStatus.active)
        .where((t) => user.canAccessProperty(t.propertyId))
        .where((t) => propertyId == null || t.propertyId == propertyId)
        .toList();

    if (activeTenants.isEmpty) {
      throw const ValidationException(
        'No active tenants found to generate monthly rent.',
      );
    }

    final existingRecords = _readMapList(dashBox.get(_rentKey(user.businessId)))
        .map((m) => RentRecordModel.fromMap(m))
        .toList();

    final existingKeys = existingRecords
        .map((r) => '${r.tenantId}_${r.billingMonth}')
        .toSet();

    final propertiesMap = <String, PgPropertyModel>{
      for (final p in _readMapList(propBox.get(_propertiesKey(user.businessId)))
          .map((m) => PgPropertyModel.fromMap(m)))
        p.id: p,
    };

    final parts = billingMonth.split('-');
    final year = int.tryParse(parts.first) ?? DateTime.now().year;
    final month = parts.length > 1
        ? (int.tryParse(parts[1]) ?? DateTime.now().month)
        : DateTime.now().month;

    final now = DateTime.now();
    var createdCount = 0;

    for (final tenant in activeTenants) {
      final compositeKey = '${tenant.id}_$billingMonth';
      if (existingKeys.contains(compositeKey)) {
        continue;
      }

      final prop = propertiesMap[tenant.propertyId];
      final billingDay = (prop?.billingDayOfMonth ?? 1).clamp(1, 28);
      final graceDays = prop?.gracePeriodDays ?? 5;
      final dueDate = DateTime(year, month, billingDay)
          .add(Duration(days: graceDays));

      final status =
          now.isAfter(dueDate) ? RentStatus.overdue : RentStatus.pending;

      final record = RentRecordModel(
        id: 'rent_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: tenant.propertyId,
        propertyName: tenant.propertyName,
        tenantId: tenant.id,
        tenantName: tenant.fullName,
        tenantPhone: tenant.phone,
        roomNumber: tenant.roomNumber,
        bedNumber: tenant.bedNumber,
        billingMonth: billingMonth,
        baseRent: tenant.monthlyRent,
        paidAmount: 0,
        dueAmount: tenant.monthlyRent,
        dueDate: dueDate,
        status: status,
        createdAt: now,
        updatedAt: now,
      );

      existingRecords.add(record);
      existingKeys.add(compositeKey);
      createdCount += 1;
    }

    if (createdCount > 0) {
      await dashBox.put(
        _rentKey(user.businessId),
        jsonEncode(existingRecords.map((e) => e.toCacheMap()).toList()),
      );
    }

    return createdCount;
  }

  Future<RentRecordModel> applyAdjustments({
    required AppUser user,
    required String rentRecordId,
    required double discountAmount,
    required double lateFeeAmount,
    String? notes,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final records = _readMapList(box.get(_rentKey(user.businessId)))
        .map((m) => RentRecordModel.fromMap(m))
        .toList();
    final index = records.indexWhere((r) => r.id == rentRecordId);
    if (index == -1) {
      throw const DatabaseException('Rent record not found.');
    }

    final current = records[index];
    final netTotal = (current.baseRent - discountAmount + lateFeeAmount)
        .clamp(0.0, double.infinity);
    final remainingDue =
        (netTotal - current.paidAmount).clamp(0.0, double.infinity);

    final now = DateTime.now();
    final resolvedStatus = _computeStatus(
      paidAmount: current.paidAmount,
      dueAmount: remainingDue,
      dueDate: current.dueDate,
      now: now,
    );

    final updated = RentRecordModel.fromEntity(
      current.copyWith(
        discountAmount: discountAmount,
        lateFeeAmount: lateFeeAmount,
        dueAmount: remainingDue,
        status: resolvedStatus,
        notes: (notes == null || notes.trim().isEmpty)
            ? current.notes
            : notes.trim(),
        updatedAt: now,
      ),
    );

    records[index] = updated;
    await box.put(
      _rentKey(user.businessId),
      jsonEncode(records.map((e) => e.toCacheMap()).toList()),
    );

    return updated;
  }

  Future<RentRecordModel> collectPayment({
    required AppUser user,
    required String rentRecordId,
    required double amount,
    required PaymentMethod method,
    required DateTime paymentDate,
    bool isAdvancePayment = false,
    String? referenceNumber,
    String? notes,
  }) async {
    await _cacheService.initialize();
    if (amount <= 0) {
      throw const ValidationException('Payment amount must be greater than zero.');
    }

    final box = _cacheService.box(StorageKeys.dashboardBox);
    final records = _readMapList(box.get(_rentKey(user.businessId)))
        .map((m) => RentRecordModel.fromMap(m))
        .toList();
    final index = records.indexWhere((r) => r.id == rentRecordId);
    if (index == -1) {
      throw const DatabaseException('Rent record not found.');
    }

    final current = records[index];
    final now = DateTime.now();
    final newPaidAmount = current.paidAmount + amount;
    final rawBalance = current.netPayable - newPaidAmount;
    final newDueAmount = rawBalance > 0 ? rawBalance : 0.0;
    final extraAdvance = rawBalance < 0 ? rawBalance.abs() : 0.0;

    final newStatus = _computeStatus(
      paidAmount: newPaidAmount,
      dueAmount: newDueAmount,
      dueDate: current.dueDate,
      now: now,
    );

    final updated = RentRecordModel.fromEntity(
      current.copyWith(
        paidAmount: newPaidAmount,
        dueAmount: newDueAmount,
        advanceAdjusted: current.advanceAdjusted + extraAdvance,
        status: newStatus,
        paymentMethod: method,
        notes: (notes == null || notes.trim().isEmpty)
            ? current.notes
            : notes.trim(),
        updatedAt: now,
      ),
    );

    records[index] = updated;
    await box.put(
      _rentKey(user.businessId),
      jsonEncode(records.map((e) => e.toCacheMap()).toList()),
    );

    final tx = PaymentTransactionModel(
      id: 'pay_${_uuid.v4()}',
      businessId: user.businessId,
      propertyId: current.propertyId,
      propertyName: current.propertyName,
      rentRecordId: current.id,
      tenantId: current.tenantId,
      tenantName: current.tenantName,
      roomNumber: current.roomNumber,
      bedNumber: current.bedNumber,
      billingMonth: current.billingMonth,
      amount: amount,
      method: method,
      isAdvancePayment: isAdvancePayment || extraAdvance > 0,
      paymentDate: paymentDate,
      referenceNumber: referenceNumber?.trim().isEmpty == true
          ? null
          : referenceNumber?.trim(),
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      recordedBy: user.fullName,
      createdAt: now,
    );

    final transactions =
        List<JsonMap>.from(_readMapList(box.get(_paymentsKey(user.businessId))))
          ..insert(0, tx.toCacheMap());
    await box.put(_paymentsKey(user.businessId), jsonEncode(transactions));

    await _appendTenantHistory(
      businessId: user.businessId,
      entry: TenantActivityEntryModel(
        id: 'thist_${_uuid.v4()}',
        tenantId: current.tenantId,
        title: 'Rent Payment Recorded',
        details:
            'Collected ${AppFormatters.currency(amount)} via ${method.label} for ${current.billingMonth}. Remaining due: ${AppFormatters.currency(newDueAmount)}.',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: current.propertyId,
        propertyName: current.propertyName,
        type: ActivityType.rentCollected,
        title: 'Rent received from ${current.tenantName}',
        subtitle: 'Room ${current.roomNumber} • ${method.label}',
        amount: amount,
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return updated;
  }

  RentStatus _computeStatus({
    required double paidAmount,
    required double dueAmount,
    required DateTime dueDate,
    required DateTime now,
  }) {
    if (dueAmount <= 0) return RentStatus.paid;
    if (paidAmount > 0) return RentStatus.partiallyPaid;
    if (now.isAfter(dueDate)) return RentStatus.overdue;
    return RentStatus.pending;
  }

  Future<void> _appendTenantHistory({
    required String businessId,
    required TenantActivityEntryModel entry,
  }) async {
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_tenantHistoryKey(businessId))).toList()
      ..insert(0, entry.toCacheMap());
    await box.put(
      _tenantHistoryKey(businessId),
      jsonEncode(list.take(300).toList()),
    );
  }

  Future<void> _appendActivity({
    required String businessId,
    required ActivityLogModel log,
  }) async {
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_activitiesKey(businessId))).toList()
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
