import 'dart:convert';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_complaint_model.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';
import 'package:uuid/uuid.dart';

typedef JsonMap = Map<String, dynamic>;

class ComplaintLocalDataSource {
  ComplaintLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;
  final Uuid _uuid = const Uuid();

  static String _complaintsKey(String businessId) => 'complaints_$businessId';
  static String _activitiesKey(String businessId) => 'activities_$businessId';

  Future<List<PgComplaintModel>> getComplaints({
    required AppUser user,
    String? propertyId,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final items = _readMapList(box.get(_complaintsKey(user.businessId)))
        .map((m) => PgComplaintModel.fromMap(m))
        .where((c) => user.canAccessProperty(c.propertyId))
        .where((c) => propertyId == null || c.propertyId == propertyId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<PgComplaintModel> saveComplaint({
    required AppUser user,
    required PgComplaint complaint,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_complaintsKey(user.businessId)))
        .map((m) => PgComplaintModel.fromMap(m))
        .toList();

    final isNew = complaint.id.trim().isEmpty;
    final now = DateTime.now();
    final complaintId = isNew ? 'cmp_${_uuid.v4()}' : complaint.id;

    final initialNotes = isNew
        ? <ComplaintNoteEntry>[
            ComplaintNoteEntryModel(
              id: 'cnote_${_uuid.v4()}',
              authorName: user.fullName,
              note: 'Service ticket created (${complaint.category.label}).',
              statusSnapshot: complaint.status,
              createdAt: now,
            ),
          ]
        : complaint.repairNotes;

    final model = PgComplaintModel(
      id: complaintId,
      businessId: user.businessId,
      propertyId: complaint.propertyId,
      propertyName: complaint.propertyName,
      roomId: complaint.roomId,
      roomNumber: complaint.roomNumber,
      bedId: complaint.bedId,
      bedNumber: complaint.bedNumber,
      tenantId: complaint.tenantId,
      tenantName: complaint.tenantName,
      category: complaint.category,
      title: complaint.title.trim(),
      description: complaint.description.trim(),
      imagePaths: complaint.imagePaths,
      priority: complaint.priority,
      status: isNew
          ? (complaint.assignedEmployeeName != null &&
                  complaint.assignedEmployeeName!.trim().isNotEmpty
              ? ComplaintStatus.assigned
              : ComplaintStatus.open)
          : complaint.status,
      assignedEmployeeId: complaint.assignedEmployeeId,
      assignedEmployeeName: complaint.assignedEmployeeName?.trim().isEmpty == true
          ? null
          : complaint.assignedEmployeeName?.trim(),
      expectedCompletionDate: complaint.expectedCompletionDate,
      resolvedDate: complaint.resolvedDate,
      repairCost: complaint.repairCost,
      resolutionDetails: complaint.resolutionDetails?.trim(),
      repairNotes: initialNotes,
      createdAt: isNew ? now : complaint.createdAt,
      updatedAt: now,
    );

    final updatedList = <PgComplaintModel>[];
    var replaced = false;
    for (final existing in list) {
      if (existing.id == complaintId) {
        updatedList.add(model);
        replaced = true;
      } else {
        updatedList.add(existing);
      }
    }
    if (!replaced) {
      updatedList.insert(0, model);
    }

    await box.put(
      _complaintsKey(user.businessId),
      jsonEncode(updatedList.map((e) => e.toCacheMap()).toList()),
    );

    if (isNew) {
      await _appendActivity(
        businessId: user.businessId,
        log: ActivityLogModel(
          id: 'act_${_uuid.v4()}',
          businessId: user.businessId,
          propertyId: model.propertyId,
          propertyName: model.propertyName,
          type: ActivityType.complaintRaised,
          title: 'Complaint: ${model.title}',
          subtitle: '${model.locationSubtitle} • ${model.priority.label}',
          actorName: user.fullName,
          createdAt: now,
        ),
      );
    }

    return model;
  }

  Future<PgComplaintModel> assignEmployee({
    required AppUser user,
    required String complaintId,
    String? employeeId,
    required String employeeName,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_complaintsKey(user.businessId)))
        .map((m) => PgComplaintModel.fromMap(m))
        .toList();

    final index = list.indexWhere((c) => c.id == complaintId);
    if (index == -1) {
      throw const DatabaseException('Complaint ticket not found.');
    }

    final current = list[index];
    final now = DateTime.now();
    final nextStatus = current.status == ComplaintStatus.open
        ? ComplaintStatus.assigned
        : current.status;

    final updatedNotes = List<ComplaintNoteEntry>.from(current.repairNotes)
      ..insert(
        0,
        ComplaintNoteEntryModel(
          id: 'cnote_${_uuid.v4()}',
          authorName: user.fullName,
          note: 'Assigned to ${employeeName.trim()}.',
          statusSnapshot: nextStatus,
          createdAt: now,
        ),
      );

    final updated = PgComplaintModel.fromEntity(
      current.copyWith(
        assignedEmployeeId: employeeId,
        assignedEmployeeName: employeeName.trim(),
        status: nextStatus,
        repairNotes: updatedNotes,
        updatedAt: now,
      ),
    );

    list[index] = updated;
    await box.put(
      _complaintsKey(user.businessId),
      jsonEncode(list.map((e) => e.toCacheMap()).toList()),
    );

    return updated;
  }

  Future<PgComplaintModel> updateComplaintStatus({
    required AppUser user,
    required String complaintId,
    required ComplaintStatus status,
    double? repairCost,
    String? resolutionDetails,
    String? note,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_complaintsKey(user.businessId)))
        .map((m) => PgComplaintModel.fromMap(m))
        .toList();

    final index = list.indexWhere((c) => c.id == complaintId);
    if (index == -1) {
      throw const DatabaseException('Complaint ticket not found.');
    }

    final current = list[index];
    final now = DateTime.now();
    final finalCost = repairCost ?? current.repairCost;
    final resolvedNote = (note != null && note.trim().isNotEmpty)
        ? note.trim()
        : 'Status updated to ${status.label}.';

    final updatedNotes = List<ComplaintNoteEntry>.from(current.repairNotes)
      ..insert(
        0,
        ComplaintNoteEntryModel(
          id: 'cnote_${_uuid.v4()}',
          authorName: user.fullName,
          note: resolvedNote,
          statusSnapshot: status,
          createdAt: now,
        ),
      );

    final updated = PgComplaintModel.fromEntity(
      current.copyWith(
        status: status,
        repairCost: finalCost,
        resolvedDate:
            status == ComplaintStatus.resolved ? now : current.resolvedDate,
        resolutionDetails:
            (resolutionDetails == null || resolutionDetails.trim().isEmpty)
                ? current.resolutionDetails
                : resolutionDetails.trim(),
        repairNotes: updatedNotes,
        updatedAt: now,
      ),
    );

    list[index] = updated;
    await box.put(
      _complaintsKey(user.businessId),
      jsonEncode(list.map((e) => e.toCacheMap()).toList()),
    );

    if (status == ComplaintStatus.resolved) {
      await _appendActivity(
        businessId: user.businessId,
        log: ActivityLogModel(
          id: 'act_${_uuid.v4()}',
          businessId: user.businessId,
          propertyId: updated.propertyId,
          propertyName: updated.propertyName,
          type: ActivityType.complaintResolved,
          title: 'Resolved: ${updated.title}',
          subtitle: updated.locationSubtitle,
          amount: finalCost > 0 ? finalCost : null,
          actorName: user.fullName,
          createdAt: now,
        ),
      );
    }

    return updated;
  }

  Future<PgComplaintModel> addRepairNote({
    required AppUser user,
    required String complaintId,
    required String note,
    String? attachmentPath,
  }) async {
    await _cacheService.initialize();
    final box = _cacheService.box(StorageKeys.dashboardBox);
    final list = _readMapList(box.get(_complaintsKey(user.businessId)))
        .map((m) => PgComplaintModel.fromMap(m))
        .toList();

    final index = list.indexWhere((c) => c.id == complaintId);
    if (index == -1) {
      throw const DatabaseException('Complaint ticket not found.');
    }

    final current = list[index];
    final now = DateTime.now();
    final updatedImages = List<String>.from(current.imagePaths);
    if (attachmentPath != null && attachmentPath.trim().isNotEmpty) {
      updatedImages.add(attachmentPath.trim());
    }

    final updatedNotes = List<ComplaintNoteEntry>.from(current.repairNotes)
      ..insert(
        0,
        ComplaintNoteEntryModel(
          id: 'cnote_${_uuid.v4()}',
          authorName: user.fullName,
          note: note.trim(),
          statusSnapshot: current.status,
          createdAt: now,
        ),
      );

    final updated = PgComplaintModel.fromEntity(
      current.copyWith(
        imagePaths: updatedImages,
        repairNotes: updatedNotes,
        updatedAt: now,
      ),
    );

    list[index] = updated;
    await box.put(
      _complaintsKey(user.businessId),
      jsonEncode(list.map((e) => e.toCacheMap()).toList()),
    );

    return updated;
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
