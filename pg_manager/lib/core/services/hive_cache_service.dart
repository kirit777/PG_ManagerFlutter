import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/utils/app_logger.dart';

final hiveCacheServiceProvider = Provider<HiveCacheService>((ref) {
  return HiveCacheService();
});

class HiveCacheService {
  bool _initialized = false;

  bool get isInitialized => _initialized;

  Future<void> initialize({String? testPath}) async {
    if (_initialized) return;

    if (testPath != null) {
      Hive.init(testPath);
    } else {
      await Hive.initFlutter();
    }

    await Future.wait([
      Hive.openBox<dynamic>(StorageKeys.propertiesBox),
      Hive.openBox<dynamic>(StorageKeys.dashboardBox),
      Hive.openBox<dynamic>(StorageKeys.userSessionBox),
      Hive.openBox<dynamic>(StorageKeys.offlineQueueBox),
    ]);

    _initialized = true;
    AppLogger.info('Hive local cache boxes initialized.', tag: 'HiveCache');
  }

  Box<dynamic> box(String boxName) {
    if (!Hive.isBoxOpen(boxName)) {
      throw StateError('Hive box "$boxName" has not been opened.');
    }
    return Hive.box<dynamic>(boxName);
  }

  Future<void> clearAllCaches() async {
    if (!_initialized) return;
    await Future.wait([
      Hive.box<dynamic>(StorageKeys.propertiesBox).clear(),
      Hive.box<dynamic>(StorageKeys.dashboardBox).clear(),
      Hive.box<dynamic>(StorageKeys.userSessionBox).clear(),
      Hive.box<dynamic>(StorageKeys.offlineQueueBox).clear(),
    ]);
  }
}
