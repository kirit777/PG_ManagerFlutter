import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:pg_manager/core/constants/firestore_collections.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/property_occupancy_stats.dart';
import 'package:uuid/uuid.dart';

class LocationRemoteDataSource {
  LocationRemoteDataSource({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final Uuid _uuid = const Uuid();

  Future<List<PropertyOccupancyStats>> fetchLocationsWithStats({
    required AppUser user,
  }) async {
    try {
      final results = await Future.wait([
        _firestore
            .collection(FirestoreCollections.properties)
            .where('businessId', isEqualTo: user.businessId)
            .where('isArchived', isEqualTo: false)
            .get(),
        _firestore
            .collection(FirestoreCollections.rooms)
            .where('businessId', isEqualTo: user.businessId)
            .where('isArchived', isEqualTo: false)
            .get(),
        _firestore
            .collection(FirestoreCollections.beds)
            .where('businessId', isEqualTo: user.businessId)
            .get(),
      ]);

      final properties = results[0]
          .docs
          .map((doc) => PgPropertyModel.fromMap(doc.data(), docId: doc.id))
          .where((prop) => user.canAccessProperty(prop.id))
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      final roomCounts = <String, int>{};
      for (final doc in results[1].docs) {
        final propId = doc.data()['propertyId']?.toString() ?? '';
        if (propId.isNotEmpty) {
          roomCounts[propId] = (roomCounts[propId] ?? 0) + 1;
        }
      }

      final totalBedsCounts = <String, int>{};
      final occupiedBedsCounts = <String, int>{};
      for (final doc in results[2].docs) {
        final data = doc.data();
        final propId = data['propertyId']?.toString() ?? '';
        if (propId.isEmpty) continue;
        totalBedsCounts[propId] = (totalBedsCounts[propId] ?? 0) + 1;
        if (data['status']?.toString() == 'occupied') {
          occupiedBedsCounts[propId] = (occupiedBedsCounts[propId] ?? 0) + 1;
        }
      }

      return properties.map((prop) {
        return PropertyOccupancyStats(
          property: prop,
          totalRooms: roomCounts[prop.id] ?? 0,
          totalBeds: totalBedsCounts[prop.id] ?? 0,
          occupiedBeds: occupiedBedsCounts[prop.id] ?? 0,
        );
      }).toList();
    } on FirebaseException catch (e) {
      throw DatabaseException(
        e.message ?? 'Failed to fetch PG locations.',
        code: e.code,
      );
    }
  }

  Future<PgPropertyModel> saveLocation({
    required AppUser user,
    required PgProperty property,
    String? localImagePath,
  }) async {
    try {
      final isNew = property.id.trim().isEmpty;
      final now = DateTime.now();
      final propertyId = isNew ? 'prop_${_uuid.v4()}' : property.id;

      var resolvedImageUrl = property.imageUrl;
      if (localImagePath != null && localImagePath.trim().isNotEmpty) {
        final file = File(localImagePath);
        if (await file.exists()) {
          final ref = _storage
              .ref()
              .child('businesses/${user.businessId}/properties/$propertyId.jpg');
          await ref.putFile(file);
          resolvedImageUrl = await ref.getDownloadURL();
        }
      }

      final model = PgPropertyModel(
        id: propertyId,
        businessId: user.businessId,
        name: property.name.trim(),
        address: property.address.trim(),
        city: property.city.trim(),
        state: property.state.trim(),
        postalCode: property.postalCode.trim(),
        contactNumber: property.contactNumber.trim(),
        totalFloors: property.totalFloors,
        pgCategory: property.pgCategory,
        imageUrl: resolvedImageUrl,
        latitude: property.latitude,
        longitude: property.longitude,
        description: property.description?.trim(),
        openingDate: property.openingDate,
        billingDayOfMonth: property.billingDayOfMonth,
        gracePeriodDays: property.gracePeriodDays,
        lateFeeAmount: property.lateFeeAmount,
        noticePeriodDays: property.noticePeriodDays,
        isArchived: false,
        createdAt: isNew ? now : property.createdAt,
        updatedAt: now,
      );

      final batch = _firestore.batch();
      final propRef = _firestore
          .collection(FirestoreCollections.properties)
          .doc(propertyId);

      batch.set(propRef, model.toFirestoreMap(), SetOptions(merge: true));

      final activityId = 'act_${_uuid.v4()}';
      final activityRef = _firestore
          .collection(FirestoreCollections.activityLogs)
          .doc(activityId);

      final log = ActivityLogModel(
        id: activityId,
        businessId: user.businessId,
        propertyId: propertyId,
        propertyName: model.name,
        type: ActivityType.locationUpdated,
        title: isNew
            ? 'New PG added: ${model.name}'
            : 'PG updated: ${model.name}',
        subtitle: model.shortLocation,
        actorName: user.fullName,
        createdAt: now,
      );

      batch.set(activityRef, log.toFirestoreMap());
      await batch.commit();

      return model;
    } on FirebaseException catch (e) {
      throw DatabaseException(
        e.message ?? 'Unable to save PG location.',
        code: e.code,
      );
    }
  }

  Future<void> archiveOrDeleteLocation({
    required AppUser user,
    required String propertyId,
    required bool permanentDelete,
  }) async {
    try {
      final occupiedBeds = await _firestore
          .collection(FirestoreCollections.beds)
          .where('businessId', isEqualTo: user.businessId)
          .where('propertyId', isEqualTo: propertyId)
          .where('status', isEqualTo: 'occupied')
          .limit(1)
          .get();

      if (occupiedBeds.docs.isNotEmpty) {
        throw const ValidationException(
          'Cannot remove a PG location that still has occupied beds. Check out or transfer active tenants first.',
          code: 'property-has-active-tenants',
        );
      }

      final propRef = _firestore
          .collection(FirestoreCollections.properties)
          .doc(propertyId);
      final propDoc = await propRef.get();
      final propName = propDoc.data()?['name']?.toString() ?? 'PG Location';
      final now = DateTime.now();

      final batch = _firestore.batch();
      if (permanentDelete) {
        batch.delete(propRef);
      } else {
        batch.update(propRef, <String, dynamic>{
          'isArchived': true,
          'updatedAt': Timestamp.fromDate(now),
        });
      }

      final activityId = 'act_${_uuid.v4()}';
      final activityRef = _firestore
          .collection(FirestoreCollections.activityLogs)
          .doc(activityId);
      final log = ActivityLogModel(
        id: activityId,
        businessId: user.businessId,
        propertyId: propertyId,
        propertyName: propName,
        type: ActivityType.locationUpdated,
        title: permanentDelete
            ? 'PG deleted: $propName'
            : 'PG archived: $propName',
        subtitle: 'Building status updated',
        actorName: user.fullName,
        createdAt: now,
      );
      batch.set(activityRef, log.toFirestoreMap());

      await batch.commit();
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw DatabaseException(
        e.message ?? 'Unable to update PG location status.',
        code: e.code,
      );
    }
  }
}
