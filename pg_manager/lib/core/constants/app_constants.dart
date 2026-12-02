import 'package:flutter/material.dart';

abstract final class AppConstants {
  static const String appName = 'PG Manager';
  static const String appTagline = 'PG & Hostel Management';
  static const String packageName = 'com.pgmanager.pg_manager';

  // Currency & Formatting
  static const String currencySymbol = '₹';
  static const String currencyCode = 'INR';
  static const String defaultLocaleCode = 'en_IN';

  // Pagination & Limits
  static const int defaultPageSize = 20;
  static const int maxUploadFileSizeBytes = 10 * 1024 * 1024; // 10 MB
  static const int defaultBillingDayOfMonth = 1;

  // Supported Locales (English & Hindi)
  static const List<Locale> supportedLocales = [
    Locale('en', 'US'),
    Locale('hi', 'IN'),
  ];
}