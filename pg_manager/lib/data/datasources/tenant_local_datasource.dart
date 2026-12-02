import 'dart:convert';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_bed_model.dart';
import 'package:pg_manager/data/models/pg_tenant_model.dart';
import 'package:pg_manager/data/models/room_bed_history_model.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:uuid/uuid.dart';

typedef JsonMap = Map<String, dynamic>;

class TenantLocalDataSource {
  TenantLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;
  final Uuid _uuid = const Uuid();

  static String _tenantsKey(String businessId) => 'tenants_$businessId';
  static String _tenantDocsKey(String businessId) => 'tenant_docs_$businessId';
  static String _tenantHistoryKey(String businessId) =>
      'tenant_history_$businessId';
  static String _bedsKey(String businessId) => 'beds_$businessId';
  static String _roomHistoryKey(String businessId) =>
      'room_bed_history_$businessId';
  static String _rentKey(String businessId) => 'rent_records_$businessId';
  static String _activitiesKey(String businessId) => 'activities_$businessId';

  Future<List<PgTenantModel>> getTenants({
    required AppUser user,
    String? propertyId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_tenantsKey(user.businessId)))
        .map((m) => PgTenantModel.fromMap(m))
        .where((t) => user.canAccessProperty(t.propertyId))
        .where((t) => propertyId == null || t.propertyId == propertyId)
        .toList()
      ..sort((a, b) {
        if (a.isActive != b.isActive) {
          return a.isActive ? -1 : 1;
        }
        return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
      });
    return list;
  }

  Future<List<TenantDocumentItemModel>> getTenantDocuments({
    required AppUser user,
    required String tenantId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    return _readMapList(box.get(_tenantDocsKey(user.businessId)))
        .map((m) => TenantDocumentItemModel.fromMap(m))
        .where((d) => d.tenantId == tenantId)
        .toList()
      ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
  }

  Future<List<TenantPaymentSummaryItem>> getTenantPayments({
    required AppUser user,
    required String tenantId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final tenants = _readMapList(box.get(_tenantsKey(user.businessId)))
        .map((m) => PgTenantModel.fromMap(m))
        .toList();
    final tenantIdx = tenants.indexWhere((t) => t.id == tenantId);

    final items = <TenantPaymentSummaryItem>[];
    if (tenantIdx != -1 && tenants[tenantIdx].securityDeposit > 0) {
      final t = tenants[tenantIdx];
      items.add(
        TenantPaymentSummaryItem(
          id: 'dep_${t.id}',
          title: 'Security Deposit',
          amount: t.securityDeposit,
          status: t.depositRefunded ? 'Refunded' : 'Held',
          date: t.joiningDate,
        ),
      );
    }

    final rents = _readMapList(box.get(_rentKey(user.businessId)))
        .where((r) => r['tenantId']?.toString() == tenantId);

    for (final r in rents) {
      final paid = (r['paidAmount'] as num?)?.toDouble() ?? 0.0;
      final due = (r['dueAmount'] as num?)?.toDouble() ?? 0.0;
      final total = paid + due;
      items.add(
        TenantPaymentSummaryItem(
          id: (r['id'] ?? _uuid.v4()).toString(),
          title: 'Monthly Rent (${r['billingMonth'] ?? ''})',
          amount: total > 0 ? total : paid,
          status: (r['status'] ?? 'Paid').toString(),
          date: DateTime.tryParse(r['updatedAt']?.toString() ?? '') ??
              DateTime.now(),
          method: r['paymentMethod']?.toString(),
        ),
      );
    }

    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  Future<List<TenantActivityEntryModel>> getTenantHistory({
    required AppUser user,
    required String tenantId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    return _readMapList(box.get(_tenantHistoryKey(user.businessId)))
        .map((m) => TenantActivityEntryModel.fromMap(m))
        .where((h) => h.tenantId == tenantId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<PgTenantModel> saveTenant({
    required AppUser user,
    required PgTenant tenant,
    String? localPhotoPath,
    String? localIdDocumentPath,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final tenants = _readMapList(box.get(_tenantsKey(user.businessId)))
        .map((m) => PgTenantModel.fromMap(m))
        .toList();
    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();

    final isNew = tenant.id.trim().isEmpty;
    final now = DateTime.now();
    final tenantId = isNew ? 'ten_${_uuid.v4()}' : tenant.id;
    final resolvedPhoto =
        (localPhotoPath != null && localPhotoPath.trim().isNotEmpty)
            ? localPhotoPath.trim()
            : tenant.photoPath;

    if (isNew) {
      final bedIndex = beds.indexWhere((b) => b.id == tenant.bedId);
      if (bedIndex == -1) {
        throw const ValidationException('Selected bed was not found.');
      }
      final targetBed = beds[bedIndex];
      if (targetBed.isOccupied) {
        throw ValidationException(
          '${targetBed.bedNumber} in Room ${targetBed.roomNumber} is already occupied.',
        );
      }

      beds[bedIndex] = PgBedModel.fromEntity(
        targetBed.copyWith(
          status: BedStatus.occupied,
          tenantId: tenantId,
          tenantName: tenant.fullName.trim(),
          tenantPhone: tenant.phone.trim(),
          monthlyRent: tenant.monthlyRent,
          updatedAt: now,
        ),
      );
      await box.put(
        _bedsKey(user.businessId),
        jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
      );
    }

    final model = PgTenantModel(
      id: tenantId,
      businessId: user.businessId,
      propertyId: tenant.propertyId,
      propertyName: tenant.propertyName,
      roomId: tenant.roomId,
      roomNumber: tenant.roomNumber,
      bedId: tenant.bedId,
      bedNumber: tenant.bedNumber,
      photoPath: resolvedPhoto,
      fullName: tenant.fullName.trim(),
      phone: tenant.phone.trim(),
      email: tenant.email?.trim().isEmpty == true ? null : tenant.email?.trim(),
      dateOfBirth: tenant.dateOfBirth,
      permanentAddress: tenant.permanentAddress.trim(),
      emergencyContactName: tenant.emergencyContactName.trim(),
      emergencyContactPhone: tenant.emergencyContactPhone.trim(),
      guardianName: tenant.guardianName?.trim().isEmpty == true
          ? null
          : tenant.guardianName?.trim(),
      guardianPhone: tenant.guardianPhone?.trim().isEmpty == true
          ? null
          : tenant.guardianPhone?.trim(),
      guardianRelation: tenant.guardianRelation?.trim().isEmpty == true
          ? null
          : tenant.guardianRelation?.trim(),
      identityDocType: tenant.identityDocType,
      identityDocNumber: tenant.identityDocNumber.trim(),
      policeVerificationStatus: tenant.policeVerificationStatus,
      agreementNotes: tenant.agreementNotes?.trim().isEmpty == true
          ? null
          : tenant.agreementNotes?.trim(),
      joiningDate: tenant.joiningDate,
      expectedLeavingDate: tenant.expectedLeavingDate,
      actualLeavingDate: tenant.actualLeavingDate,
      monthlyRent: tenant.monthlyRent,
      securityDeposit: tenant.securityDeposit,
      depositRefunded: tenant.depositRefunded,
      checkoutNotes: tenant.checkoutNotes,
      status: isNew ? TenantStatus.active : tenant.status,
      createdAt: isNew ? now : tenant.createdAt,
      updatedAt: now,
    );

    final updatedTenants = <PgTenantModel>[];
    var replaced = false;
    for (final existing in tenants) {
      if (existing.id == tenantId) {
        updatedTenants.add(model);
        replaced = true;
      } else {
        updatedTenants.add(existing);
      }
    }
    if (!replaced) {
      updatedTenants.add(model);
    }

    await box.put(
      _tenantsKey(user.businessId),
      jsonEncode(updatedTenants.map((e) => e.toCacheMap()).toList()),
    );

    if (!isNew && model.isActive) {
      final bedIndex = beds.indexWhere((b) => b.id == model.bedId);
      if (bedIndex != -1) {
        beds[bedIndex] = PgBedModel.fromEntity(
          beds[bedIndex].copyWith(
            tenantName: model.fullName,
            tenantPhone: model.phone,
            monthlyRent: model.monthlyRent,
            updatedAt: now,
          ),
        );
        await box.put(
          _bedsKey(user.businessId),
          jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
        );
      }
    }

    if (localIdDocumentPath != null && localIdDocumentPath.trim().isNotEmpty) {
      await addTenantDocument(
        user: user,
        tenantId: tenantId,
        category: TenantDocumentCategory.identityProof,
        title: '${model.identityDocType.label} (${model.maskedIdNumber})',
        localFilePath: localIdDocumentPath.trim(),
      );
    }

    await _appendTenantHistory(
      businessId: user.businessId,
      entry: TenantActivityEntryModel(
        id: 'thist_${_uuid.v4()}',
        tenantId: tenantId,
        title: isNew ? 'Tenant Checked In' : 'Tenant Profile Updated',
        details: isNew
            ? 'Checked into ${model.propertyName} (${model.roomBedLabel}) at ${AppFormatters.currency(model.monthlyRent)}/mo.'
            : 'Updated personal, agreement, or verification details.',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    if (isNew) {
      await _appendRoomHistory(
        businessId: user.businessId,
        entry: RoomBedHistoryModel(
          id: 'hist_${_uuid.v4()}',
          businessId: user.businessId,
          propertyId: model.propertyId,
          roomId: model.roomId,
          roomNumber: model.roomNumber,
          bedId: model.bedId,
          bedNumber: model.bedNumber,
          title: 'Tenant Checked In (${model.bedNumber})',
          details:
              '${model.fullName} checked into Room ${model.roomNumber} (${model.bedNumber}).',
          actorName: user.fullName,
          createdAt: now,
        ),
      );

      await _appendActivity(
        businessId: user.businessId,
        log: ActivityLogModel(
          id: 'act_${_uuid.v4()}',
          businessId: user.businessId,
          propertyId: model.propertyId,
          propertyName: model.propertyName,
          type: ActivityType.tenantCheckedIn,
          title: '${model.fullName} checked in',
          subtitle: '${model.roomBedLabel} • ${model.propertyName}',
          amount: model.monthlyRent,
          actorName: user.fullName,
          createdAt: now,
        ),
      );
    }

    return model;
  }

  Future<TenantDocumentItemModel> addTenantDocument({
    required AppUser user,
    required String tenantId,
    required TenantDocumentCategory category,
    required String title,
    required String localFilePath,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final docs = _readMapList(box.get(_tenantDocsKey(user.businessId)))
        .map((m) => TenantDocumentItemModel.fromMap(m))
        .toList();

    final now = DateTime.now();
    final doc = TenantDocumentItemModel(
      id: 'doc_${_uuid.v4()}',
      businessId: user.businessId,
      tenantId: tenantId,
      category: category,
      title: title.trim(),
      storagePath: localFilePath.trim(),
      uploadedBy: user.fullName,
      uploadedAt: now,
      isVerified: true,
    );

    docs.insert(0, doc);
    await box.put(
      _tenantDocsKey(user.businessId),
      jsonEncode(docs.map((e) => e.toCacheMap()).toList()),
    );

    await _appendTenantHistory(
      businessId: user.businessId,
      entry: TenantActivityEntryModel(
        id: 'thist_${_uuid.v4()}',
        tenantId: tenantId,
        title: 'Document Uploaded',
        details: '${category.label}: ${doc.title}',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return doc;
  }

  Future<PgTenantModel> updatePoliceVerification({
    required AppUser user,
    required String tenantId,
    required PoliceVerificationStatus status,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final tenants = _readMapList(box.get(_tenantsKey(user.businessId)))
        .map((m) => PgTenantModel.fromMap(m))
        .toList();

    final index = tenants.indexWhere((t) => t.id == tenantId);
    if (index == -1) {
      throw const DatabaseException('Tenant not found.');
    }

    final now = DateTime.now();
    final updated = PgTenantModel.fromEntity(
      tenants[index].copyWith(
        policeVerificationStatus: status,
        updatedAt: now,
      ),
    );
    tenants[index] = updated;

    await box.put(
      _tenantsKey(user.businessId),
      jsonEncode(tenants.map((e) => e.toCacheMap()).toList()),
    );

    await _appendTenantHistory(
      businessId: user.businessId,
      entry: TenantActivityEntryModel(
        id: 'thist_${_uuid.v4()}',
        tenantId: tenantId,
        title: 'Police Verification Updated',
        details: 'Status updated to ${status.label}.',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return updated;
  }

  Future<PgTenantModel> transferTenantRoom({
    required AppUser user,
    required String tenantId,
    required String targetPropertyId,
    required String targetPropertyName,
    required String targetRoomId,
    required String targetRoomNumber,
    required String targetBedId,
    required String targetBedNumber,
    required double newMonthlyRent,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final tenants = _readMapList(box.get(_tenantsKey(user.businessId)))
        .map((m) => PgTenantModel.fromMap(m))
        .toList();
    final tenantIdx = tenants.indexWhere((t) => t.id == tenantId);
    if (tenantIdx == -1) {
      throw const DatabaseException('Tenant record not found.');
    }

    final tenant = tenants[tenantIdx];
    if (!tenant.isActive) {
      throw const ValidationException(
        'Only active tenants can be transferred to another room.',
      );
    }
    if (tenant.bedId == targetBedId) {
      throw const ValidationException('Select a different target bed.');
    }

    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();
    final targetBedIdx = beds.indexWhere((b) => b.id == targetBedId);
    if (targetBedIdx == -1) {
      throw const DatabaseException('Target bed not found.');
    }
    if (beds[targetBedIdx].isOccupied) {
      throw ValidationException(
        '$targetBedNumber in Room $targetRoomNumber is already occupied.',
      );
    }

    final now = DateTime.now();
    final sourceBedIdx = beds.indexWhere((b) => b.id == tenant.bedId);
    if (sourceBedIdx != -1) {
      beds[sourceBedIdx] = PgBedModel.fromEntity(
        beds[sourceBedIdx].copyWith(
          status: BedStatus.available,
          clearTenant: true,
          updatedAt: now,
        ),
      );
    }

    beds[targetBedIdx] = PgBedModel.fromEntity(
      beds[targetBedIdx].copyWith(
        status: BedStatus.occupied,
        tenantId: tenant.id,
        tenantName: tenant.fullName,
        tenantPhone: tenant.phone,
        monthlyRent: newMonthlyRent,
        updatedAt: now,
      ),
    );

    final previousLocation = '${tenant.propertyName} (${tenant.roomBedLabel})';
    final updatedTenant = PgTenantModel.fromEntity(
      tenant.copyWith(
        propertyId: targetPropertyId,
        propertyName: targetPropertyName,
        roomId: targetRoomId,
        roomNumber: targetRoomNumber,
        bedId: targetBedId,
        bedNumber: targetBedNumber,
        monthlyRent: newMonthlyRent,
        updatedAt: now,
      ),
    );
    tenants[tenantIdx] = updatedTenant;

    await box.put(
      _bedsKey(user.businessId),
      jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
    );
    await box.put(
      _tenantsKey(user.businessId),
      jsonEncode(tenants.map((e) => e.toCacheMap()).toList()),
    );

    await _appendTenantHistory(
      businessId: user.businessId,
      entry: TenantActivityEntryModel(
        id: 'thist_${_uuid.v4()}',
        tenantId: tenantId,
        title: 'Room Transfer Completed',
        details:
            'Moved from $previousLocation to $targetPropertyName (Room $targetRoomNumber • $targetBedNumber).',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: targetPropertyId,
        propertyName: targetPropertyName,
        type: ActivityType.locationUpdated,
        title: '${tenant.fullName} transferred',
        subtitle: 'Room $targetRoomNumber • $targetBedNumber',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return updatedTenant;
  }

  Future<PgTenantModel> checkOutTenant({
    required AppUser user,
    required String tenantId,
    required DateTime actualLeavingDate,
    required bool depositRefunded,
    String? checkoutNotes,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);

    final tenants = _readMapList(box.get(_tenantsKey(user.businessId)))
        .map((m) => PgTenantModel.fromMap(m))
        .toList();
    final tenantIdx = tenants.indexWhere((t) => t.id == tenantId);
    if (tenantIdx == -1) {
      throw const DatabaseException('Tenant not found.');
    }

    final tenant = tenants[tenantIdx];
    final now = DateTime.now();

    final beds = _readMapList(box.get(_bedsKey(user.businessId)))
        .map((m) => PgBedModel.fromMap(m))
        .toList();
    final bedIdx = beds.indexWhere((b) => b.id == tenant.bedId);
    if (bedIdx != -1) {
      beds[bedIdx] = PgBedModel.fromEntity(
        beds[bedIdx].copyWith(
          status: BedStatus.available,
          clearTenant: true,
          updatedAt: now,
        ),
      );
      await box.put(
        _bedsKey(user.businessId),
        jsonEncode(beds.map((e) => e.toCacheMap()).toList()),
      );
    }

    final updatedTenant = PgTenantModel.fromEntity(
      tenant.copyWith(
        status: TenantStatus.checkedOut,
        actualLeavingDate: actualLeavingDate,
        depositRefunded: depositRefunded,
        checkoutNotes: checkoutNotes?.trim().isEmpty == true
            ? null
            : checkoutNotes?.trim(),
        updatedAt: now,
      ),
    );
    tenants[tenantIdx] = updatedTenant;

    await box.put(
      _tenantsKey(user.businessId),
      jsonEncode(tenants.map((e) => e.toCacheMap()).toList()),
    );

    await _appendTenantHistory(
      businessId: user.businessId,
      entry: TenantActivityEntryModel(
        id: 'thist_${_uuid.v4()}',
        tenantId: tenantId,
        title: 'Tenant Checked Out',
        details:
            'Checked out on ${AppFormatters.date(actualLeavingDate)} from ${tenant.roomBedLabel}. Deposit ${depositRefunded ? 'refunded' : 'settled'}.',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    await _appendRoomHistory(
      businessId: user.businessId,
      entry: RoomBedHistoryModel(
        id: 'hist_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: tenant.propertyId,
        roomId: tenant.roomId,
        roomNumber: tenant.roomNumber,
        bedId: tenant.bedId,
        bedNumber: tenant.bedNumber,
        title: 'Tenant Checked Out (${tenant.bedNumber})',
        details: '${tenant.fullName} checked out of Room ${tenant.roomNumber}.',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    await _appendActivity(
      businessId: user.businessId,
      log: ActivityLogModel(
        id: 'act_${_uuid.v4()}',
        businessId: user.businessId,
        propertyId: tenant.propertyId,
        propertyName: tenant.propertyName,
        type: ActivityType.tenantCheckedOut,
        title: '${tenant.fullName} checked out',
        subtitle: '${tenant.roomBedLabel} • ${tenant.propertyName}',
        actorName: user.fullName,
        createdAt: now,
      ),
    );

    return updatedTenant;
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

  Future<void> _appendRoomHistory({
    required String businessId,
    required RoomBedHistoryModel entry,
  }) async {
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_roomHistoryKey(businessId))).toList()
      ..insert(0, entry.toCacheMap());
    await box.put(
      _roomHistoryKey(businessId),
      jsonEncode(list.take(250).toList()),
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
    return const <JsonMap>[];
  }
}
