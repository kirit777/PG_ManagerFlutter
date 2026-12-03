import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';

final appLocaleProvider =
    NotifierProvider<AppLocaleNotifier, Locale>(AppLocaleNotifier.new);

class AppLocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final storage = ref.watch(localStorageServiceProvider);
    final saved = storage.getString(StorageKeys.localeCode) ?? 'en';
    final isSupported =
        AppStrings.supportedLanguages.any((lang) => lang.code == saved);
    return Locale(isSupported ? saved : 'en');
  }

  Future<void> setLanguageCode(String code) async {
    final normalized = code.trim().toLowerCase();
    final isSupported =
        AppStrings.supportedLanguages.any((lang) => lang.code == normalized);
    final finalCode = isSupported ? normalized : 'en';
    state = Locale(finalCode);
    final storage = ref.read(localStorageServiceProvider);
    await storage.setString(StorageKeys.localeCode, finalCode);
  }
}
