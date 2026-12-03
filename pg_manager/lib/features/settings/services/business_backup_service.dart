import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:share_plus/share_plus.dart';

abstract final class BusinessBackupService {
  static Future<String> buildBackupJson({
    required HiveCacheService cacheService,
    required AppUser user,
  }) async {
    await cacheService.initialize();
    final propBox = cacheService.box(StorageKeys.propertiesBox);
    final dashBox = cacheService.box(StorageKeys.dashboardBox);
    final bizId = user.businessId;

    final payload = <String, dynamic>{
      'exportedAt': DateTime.now().toIso8601String(),
      'businessId': bizId,
      'businessName': user.businessName,
      'ownerPhone': user.phone,
      'properties': _decodeOrEmpty(propBox.get('properties_$bizId')),
      'rooms': _decodeOrEmpty(dashBox.get('rooms_$bizId')),
      'beds': _decodeOrEmpty(dashBox.get('beds_$bizId')),
      'tenants': _decodeOrEmpty(dashBox.get('tenants_$bizId')),
      'rentRecords': _decodeOrEmpty(dashBox.get('rent_records_$bizId')),
      'payments': _decodeOrEmpty(dashBox.get('payments_$bizId')),
      'expenses': _decodeOrEmpty(dashBox.get('expenses_$bizId')),
      'complaints': _decodeOrEmpty(dashBox.get('complaints_$bizId')),
      'employees': _decodeOrEmpty(dashBox.get('employees_$bizId')),
      'salaries': _decodeOrEmpty(dashBox.get('salaries_$bizId')),
      'notices': _decodeOrEmpty(dashBox.get('notices_$bizId')),
      'visitors': _decodeOrEmpty(dashBox.get('visitors_$bizId')),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static Future<void> exportAndShareBackup({
    required HiveCacheService cacheService,
    required AppUser user,
  }) async {
    final jsonString = await buildBackupJson(
      cacheService: cacheService,
      user: user,
    );
    final dir = await getTemporaryDirectory();
    final dateTag = DateTime.now().toIso8601String().split('T').first;
    final file = File('${dir.path}/PG_Manager_Backup_$dateTag.json');
    await file.writeAsString(jsonString);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: '${user.businessName} - PG Manager Backup ($dateTag)',
    );
  }

  static dynamic _decodeOrEmpty(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      try {
        return jsonDecode(raw);
      } catch (_) {
        return const <dynamic>[];
      }
    }
    return const <dynamic>[];
  }
}
