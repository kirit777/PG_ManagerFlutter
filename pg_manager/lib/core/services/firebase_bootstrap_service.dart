import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/utils/app_logger.dart';

final firebaseBootstrapServiceProvider =
    Provider<FirebaseBootstrapService>((ref) {
  return FirebaseBootstrapService();
});

class FirebaseBootstrapService {
  bool _isConfigured = false;
  String? _statusMessage;

  bool get isConfigured => _isConfigured;
  String get statusMessage =>
      _statusMessage ?? 'Firebase awaiting platform configuration.';

  Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _isConfigured = true;
      _statusMessage = 'Firebase connected successfully.';
      AppLogger.info(_statusMessage!, tag: 'FirebaseBootstrap');
    } on FirebaseException catch (e) {
      _isConfigured = false;
      _statusMessage =
          'Firebase native config pending (${e.code}). Local mode active.';
      AppLogger.warning(_statusMessage!, tag: 'FirebaseBootstrap');
    } catch (e) {
      _isConfigured = false;
      _statusMessage = 'Firebase native config pending. Local mode active.';
      AppLogger.warning(_statusMessage!, tag: 'FirebaseBootstrap');
    }
  }
}