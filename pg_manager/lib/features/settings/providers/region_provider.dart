import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';

class CountryRegionConfig extends Equatable {
  const CountryRegionConfig({
    required this.isoCode,
    required this.name,
    required this.flag,
    required this.phoneCode,
    required this.currencySymbol,
  });

  final String isoCode;
  final String name;
  final String flag;
  final String phoneCode;
  final String currencySymbol;

  static const CountryRegionConfig india = CountryRegionConfig(
    isoCode: 'IN',
    name: 'India',
    flag: '🇮🇳',
    phoneCode: '+91',
    currencySymbol: '₹',
  );

  static String currencyForCode(String isoCode) {
    return switch (isoCode.toUpperCase()) {
      'IN' => '₹',
      'US' || 'CA' || 'AU' || 'SG' => r'$',
      'GB' => '£',
      'DE' || 'FR' || 'ES' || 'IT' || 'NL' => '€',
      'AE' => 'AED ',
      'SA' => 'SAR ',
      'JP' || 'CN' => '¥',
      'RU' => '₽',
      'ID' => 'Rp ',
      'PK' || 'BD' => 'Rs ',
      _ => '₹',
    };
  }

  factory CountryRegionConfig.fromCscCountry(csc.Country country) {
    final rawPhone = country.phoneCode.trim();
    final formattedPhone = rawPhone.startsWith('+') ? rawPhone : '+$rawPhone';
    return CountryRegionConfig(
      isoCode: country.isoCode,
      name: country.name,
      flag: country.flag,
      phoneCode: formattedPhone,
      currencySymbol: currencyForCode(country.isoCode),
    );
  }

  @override
  List<Object?> get props => [isoCode, name, flag, phoneCode, currencySymbol];
}

final allCountriesProvider = FutureProvider<List<csc.Country>>((ref) async {
  final countries = await csc.getAllCountries();
  countries.sort((a, b) => a.name.compareTo(b.name));
  return countries;
});

final statesForCountryProvider =
    FutureProvider.family<List<csc.State>, String>((ref, countryCode) async {
  final states = await csc.getStatesOfCountry(countryCode);
  states.sort((a, b) => a.name.compareTo(b.name));
  return states;
});

final citiesForStateProvider = FutureProvider.family<List<csc.City>,
    ({String countryCode, String stateCode})>((ref, args) async {
  final cities = await csc.getStateCities(args.countryCode, args.stateCode);
  cities.sort((a, b) => a.name.compareTo(b.name));
  return cities;
});

final appRegionProvider =
    NotifierProvider<AppRegionNotifier, CountryRegionConfig>(
  AppRegionNotifier.new,
);

class AppRegionNotifier extends Notifier<CountryRegionConfig> {
  @override
  CountryRegionConfig build() {
    final storage = ref.watch(localStorageServiceProvider);
    final savedCode =
        storage.getString(StorageKeys.selectedCountryCode) ?? 'IN';
    if (savedCode == 'IN') {
      return CountryRegionConfig.india;
    }
    _hydrateSavedCountry(savedCode);
    return CountryRegionConfig(
      isoCode: savedCode,
      name: savedCode,
      flag: '🌍',
      phoneCode: '+91',
      currencySymbol: CountryRegionConfig.currencyForCode(savedCode),
    );
  }

  Future<void> _hydrateSavedCountry(String isoCode) async {
    final country = await csc.getCountryFromCode(isoCode);
    if (country != null) {
      state = CountryRegionConfig.fromCscCountry(country);
    }
  }

  Future<void> setCountry(csc.Country country) async {
    state = CountryRegionConfig.fromCscCountry(country);
    final storage = ref.read(localStorageServiceProvider);
    await storage.setString(StorageKeys.selectedCountryCode, country.isoCode);
  }
}
