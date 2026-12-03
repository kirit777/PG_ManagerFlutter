import 'dart:convert';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/models/operations_models.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_notice.dart';
import 'package:pg_manager/domain/entities/pg_visitor.dart';
import 'package:uuid/uuid.dart';

class OperationsLocalDataSource {
  OperationsLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;
  final Uuid _uuid = const Uuid();

  static String _noticesKey(String businessId) => 'notices_$businessId';
  static String _visitorsKey(String businessId) => 'visitors_$businessId';

  Future<List<PgNoticeModel>> getNotices({
    required AppUser user,
    String? propertyId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    return _readMapList(box.get(_noticesKey(user.businessId)))
        .map((m) => PgNoticeModel.fromMap(m))
        .where(
          (n) =>
              n.propertyId == null ||
              (user.canAccessProperty(n.propertyId!) &&
                  (propertyId == null || n.propertyId == propertyId)),
        )
        .toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });
  }

  Future<PgNoticeModel> saveNotice({
    required AppUser user,
    required PgNotice notice,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_noticesKey(user.businessId)))
        .map((m) => PgNoticeModel.fromMap(m))
        .toList();

    final isNew = notice.id.trim().isEmpty;
    final now = DateTime.now();
    final noticeId = isNew ? 'not_${_uuid.v4()}' : notice.id;

    final model = PgNoticeModel(
      id: noticeId,
      businessId: user.businessId,
      propertyId: notice.propertyId,
      propertyName: (notice.propertyId == null || notice.propertyId!.isEmpty)
          ? 'All Locations'
          : notice.propertyName,
      title: notice.title.trim(),
      message: notice.message.trim(),
      category: notice.category,
      isPinned: notice.isPinned,
      publishedBy: user.fullName,
      createdAt: isNew ? now : notice.createdAt,
      updatedAt: now,
    );

    final updated = <PgNoticeModel>[];
    var replaced = false;
    for (final item in list) {
      if (item.id == noticeId) {
        updated.add(model);
        replaced = true;
      } else {
        updated.add(item);
      }
    }
    if (!replaced) {
      updated.insert(0, model);
    }

    await box.put(
      _noticesKey(user.businessId),
      jsonEncode(updated.map((e) => e.toCacheMap()).toList()),
    );

    return model;
  }

  Future<void> deleteNotice({
    required AppUser user,
    required String noticeId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final updated = _readMapList(box.get(_noticesKey(user.businessId)))
        .map((m) => PgNoticeModel.fromMap(m))
        .where((n) => n.id != noticeId)
        .toList();

    await box.put(
      _noticesKey(user.businessId),
      jsonEncode(updated.map((e) => e.toCacheMap()).toList()),
    );
  }

  Future<List<PgVisitorModel>> getVisitors({
    required AppUser user,
    String? propertyId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    return _readMapList(box.get(_visitorsKey(user.businessId)))
        .map((m) => PgVisitorModel.fromMap(m))
        .where((v) => user.canAccessProperty(v.propertyId))
        .where((v) => propertyId == null || v.propertyId == propertyId)
        .toList()
      ..sort((a, b) {
        if (a.isInside != b.isInside) return a.isInside ? -1 : 1;
        return b.checkInTime.compareTo(a.checkInTime);
      });
  }

  Future<PgVisitorModel> logVisitorEntry({
    required AppUser user,
    required PgVisitor visitor,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_visitorsKey(user.businessId)))
        .map((m) => PgVisitorModel.fromMap(m))
        .toList();

    final now = DateTime.now();
    final model = PgVisitorModel(
      id: 'vis_${_uuid.v4()}',
      businessId: user.businessId,
      propertyId: visitor.propertyId,
      propertyName: visitor.propertyName,
      visitorName: visitor.visitorName.trim(),
      visitorPhone: visitor.visitorPhone.trim(),
      purpose: visitor.purpose,
      roomNumber: visitor.roomNumber?.trim().isEmpty == true
          ? null
          : visitor.roomNumber?.trim(),
      hostTenantName: visitor.hostTenantName?.trim().isEmpty == true
          ? null
          : visitor.hostTenantName?.trim(),
      idProofLastFour: visitor.idProofLastFour?.trim().isEmpty == true
          ? null
          : visitor.idProofLastFour?.trim(),
      notes: visitor.notes?.trim().isEmpty == true ? null : visitor.notes?.trim(),
      checkInTime: visitor.checkInTime,
      loggedBy: user.fullName,
      createdAt: now,
      updatedAt: now,
    );

    list.insert(0, model);
    await box.put(
      _visitorsKey(user.businessId),
      jsonEncode(list.map((e) => e.toCacheMap()).toList()),
    );

    return model;
  }

  Future<PgVisitorModel> markVisitorCheckOut({
    required AppUser user,
    required String visitorId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_visitorsKey(user.businessId)))
        .map((m) => PgVisitorModel.fromMap(m))
        .toList();

    final index = list.indexWhere((v) => v.id == visitorId);
    if (index == -1) {
      throw const DatabaseException('Visitor log entry not found.');
    }

    final now = DateTime.now();
    final current = list[index];
    final updated = PgVisitorModel(
      id: current.id,
      businessId: current.businessId,
      propertyId: current.propertyId,
      propertyName: current.propertyName,
      visitorName: current.visitorName,
      visitorPhone: current.visitorPhone,
      purpose: current.purpose,
      roomNumber: current.roomNumber,
      hostTenantName: current.hostTenantName,
      idProofLastFour: current.idProofLastFour,
      notes: current.notes,
      checkInTime: current.checkInTime,
      checkOutTime: now,
      loggedBy: current.loggedBy,
      createdAt: current.createdAt,
      updatedAt: now,
    );
    list[index] = updated;

    await box.put(
      _visitorsKey(user.businessId),
      jsonEncode(list.map((e) => e.toCacheMap()).toList()),
    );

    return updated;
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
