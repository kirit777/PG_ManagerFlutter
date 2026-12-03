abstract final class StorageKeys {
  // SharedPreferences Keys
  static const String onboardingCompleted = 'onboarding_completed';
  static const String selectedPropertyId = 'selected_property_id';
  static const String themeMode = 'theme_mode';
  static const String localeCode = 'locale_code';
  static const String selectedCountryCode = 'selected_country_code';
  static const String activeBusinessId = 'active_business_id';

  // Hive Cache Box Names
  static const String propertiesBox = 'cache_properties';
  static const String dashboardBox = 'cache_dashboard';
  static const String userSessionBox = 'cache_user_session';
  static const String offlineQueueBox = 'cache_offline_queue';
}