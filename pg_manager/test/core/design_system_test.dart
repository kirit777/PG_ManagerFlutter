import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/presentation/providers/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppFormatters', () {
    test('formats Indian currency with proper lakhs/thousands grouping', () {
      expect(AppFormatters.currency(124500), '₹1,24,500');
      expect(AppFormatters.currency(6500), '₹6,500');
    });

    test('formats occupancy percentage accurately', () {
      expect(AppFormatters.percentage(32 / 37), '86%');
      expect(AppFormatters.percentage(0), '0%');
    });
  });

  group('AppValidators', () {
    test('validates email and Indian mobile numbers', () {
      expect(AppValidators.email('owner@pgmanager.com'), isNull);
      expect(AppValidators.email('invalid-email'), isNotNull);

      expect(AppValidators.mobileNumber('9876543210'), isNull);
      expect(AppValidators.mobileNumber('+91 9876543210'), isNull);
      expect(AppValidators.mobileNumber('12345'), isNotNull);
    });

    test('validates positive currency amounts', () {
      expect(AppValidators.positiveAmount('6500'), isNull);
      expect(AppValidators.positiveAmount('0'), isNotNull);
      expect(AppValidators.positiveAmount('0', allowZero: true), isNull);
    });
  });

  group('ThemeModeNotifier', () {
    test('toggles and persists light and dark theme modes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          localStorageServiceProvider.overrideWithValue(
            LocalStorageService(prefs),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.light);

      await container.read(themeModeProvider.notifier).toggleLightDark();
      expect(container.read(themeModeProvider), ThemeMode.dark);
    });
  });
}