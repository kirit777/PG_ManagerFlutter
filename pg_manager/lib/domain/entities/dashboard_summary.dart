import 'package:equatable/equatable.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';

class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.totalLocations,
    required this.totalRooms,
    required this.totalBeds,
    required this.occupiedBeds,
    required this.availableBeds,
    required this.monthlyCollection,
    required this.pendingDues,
    required this.monthlyExpenses,
    required this.openComplaints,
    required this.unreadNotifications,
    required this.recentActivities,
  });

  const DashboardSummary.empty()
      : totalLocations = 0,
        totalRooms = 0,
        totalBeds = 0,
        occupiedBeds = 0,
        availableBeds = 0,
        monthlyCollection = 0,
        pendingDues = 0,
        monthlyExpenses = 0,
        openComplaints = 0,
        unreadNotifications = 0,
        recentActivities = const <ActivityLog>[];

  final int totalLocations;
  final int totalRooms;
  final int totalBeds;
  final int occupiedBeds;
  final int availableBeds;
  final double monthlyCollection;
  final double pendingDues;
  final double monthlyExpenses;
  final int openComplaints;
  final int unreadNotifications;
  final List<ActivityLog> recentActivities;

  double get occupancyRatio => totalBeds <= 0 ? 0.0 : occupiedBeds / totalBeds;

  double get netOperatingIncome => monthlyCollection - monthlyExpenses;

  @override
  List<Object?> get props => [
        totalLocations,
        totalRooms,
        totalBeds,
        occupiedBeds,
        availableBeds,
        monthlyCollection,
        pendingDues,
        monthlyExpenses,
        openComplaints,
        unreadNotifications,
        recentActivities,
      ];
}
