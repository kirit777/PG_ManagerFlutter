import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_manager/core/constants/firestore_collections.dart';
import 'package:pg_manager/core/errors/app_exception.dart';
import 'package:pg_manager/data/models/activity_log_model.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/dashboard_summary.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';

class DashboardRemoteDataSource {
  DashboardRemoteDataSource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<List<PgPropertyModel>> fetchAccessibleProperties({
    required AppUser user,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(FirestoreCollections.properties)
          .where('businessId', isEqualTo: user.businessId)
          .where('isArchived', isEqualTo: false)
          .get();

      final properties = snapshot.docs
          .map((doc) => PgPropertyModel.fromMap(doc.data(), docId: doc.id))
          .where((prop) => user.canAccessProperty(prop.id))
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      return properties;
    } on FirebaseException catch (e) {
      throw DatabaseException(
        e.message ?? 'Unable to load PG locations.',
        code: e.code,
      );
    }
  }

  Future<DashboardSummary> fetchDashboardSummary({
    required AppUser user,
    required List<PgProperty> accessibleProperties,
    String? selectedPropertyId,
  }) async {
    try {
      final allowedIds = accessibleProperties.map((p) => p.id).toSet();
      if (allowedIds.isEmpty) {
        return const DashboardSummary.empty();
      }

      final targetIds = (selectedPropertyId != null &&
              selectedPropertyId.isNotEmpty &&
              allowedIds.contains(selectedPropertyId))
          ? <String>{selectedPropertyId}
          : allowedIds;

      final now = DateTime.now();
      final currentMonthKey =
          '${now.year}-${now.month.toString().padLeft(2, '0')}';

      final results = await Future.wait([
        _firestore
            .collection(FirestoreCollections.rooms)
            .where('businessId', isEqualTo: user.businessId)
            .where('isArchived', isEqualTo: false)
            .get(),
        _firestore
            .collection(FirestoreCollections.beds)
            .where('businessId', isEqualTo: user.businessId)
            .get(),
        _firestore
            .collection(FirestoreCollections.rentRecords)
            .where('businessId', isEqualTo: user.businessId)
            .get(),
        _firestore
            .collection(FirestoreCollections.expenses)
            .where('businessId', isEqualTo: user.businessId)
            .where('isArchived', isEqualTo: false)
            .get(),
        _firestore
            .collection(FirestoreCollections.complaints)
            .where('businessId', isEqualTo: user.businessId)
            .get(),
        _firestore
            .collection(FirestoreCollections.activityLogs)
            .where('businessId', isEqualTo: user.businessId)
            .orderBy('createdAt', descending: true)
            .limit(30)
            .get(),
        _firestore
            .collection(FirestoreCollections.notifications)
            .where('businessId', isEqualTo: user.businessId)
            .where('isRead', isEqualTo: false)
            .get(),
      ]);

      final roomsDocs = results[0].docs.where(
            (d) => targetIds.contains(d.data()['propertyId']?.toString()),
          );
      final bedsDocs = results[1].docs.where(
            (d) => targetIds.contains(d.data()['propertyId']?.toString()),
          );
      final rentDocs = results[2].docs.where(
            (d) => targetIds.contains(d.data()['propertyId']?.toString()),
          );
      final expenseDocs = results[3].docs.where(
            (d) => targetIds.contains(d.data()['propertyId']?.toString()),
          );
      final complaintDocs = results[4].docs.where(
            (d) => targetIds.contains(d.data()['propertyId']?.toString()),
          );

      final totalRooms = roomsDocs.length;
      final totalBeds = bedsDocs.length;
      final occupiedBeds = bedsDocs
          .where((d) => d.data()['status']?.toString() == 'occupied')
          .length;
      final availableBeds = bedsDocs
          .where((d) => d.data()['status']?.toString() == 'available')
          .length;

      double monthlyCollection = 0;
      double pendingDues = 0;
      for (final doc in rentDocs) {
        final data = doc.data();
        final billingMonth = data['billingMonth']?.toString() ?? '';
        final paidAmount = (data['paidAmount'] as num?)?.toDouble() ?? 0.0;
        final dueAmount = (data['dueAmount'] as num?)?.toDouble() ?? 0.0;
        if (billingMonth == currentMonthKey) {
          monthlyCollection += paidAmount;
        }
        if (dueAmount > 0) {
          pendingDues += dueAmount;
        }
      }

      double monthlyExpenses = 0;
      for (final doc in expenseDocs) {
        final data = doc.data();
        final monthKey = data['monthKey']?.toString() ?? '';
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        if (monthKey == currentMonthKey) {
          monthlyExpenses += amount;
        }
      }

      final openComplaints = complaintDocs.where((d) {
        final status = d.data()['status']?.toString() ?? '';
        return status == 'open' ||
            status == 'assigned' ||
            status == 'in_progress' ||
            status == 'on_hold';
      }).length;

      final recentActivities = results[5]
          .docs
          .map((doc) => ActivityLogModel.fromMap(doc.data(), docId: doc.id))
          .where((item) => targetIds.contains(item.propertyId))
          .take(10)
          .toList();

      return DashboardSummary(
        totalLocations: targetIds.length,
        totalRooms: totalRooms,
        totalBeds: totalBeds,
        occupiedBeds: occupiedBeds,
        availableBeds: availableBeds,
        monthlyCollection: monthlyCollection,
        pendingDues: pendingDues,
        monthlyExpenses: monthlyExpenses,
        openComplaints: openComplaints,
        unreadNotifications: results[6].docs.length,
        recentActivities: recentActivities,
      );
    } on FirebaseException catch (e) {
      throw DatabaseException(
        e.message ?? 'Unable to compute dashboard statistics.',
        code: e.code,
      );
    }
  }
}
