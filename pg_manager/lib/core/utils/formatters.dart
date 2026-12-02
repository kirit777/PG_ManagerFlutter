import 'package:intl/intl.dart';
import 'package:pg_manager/core/constants/app_constants.dart';

abstract final class AppFormatters {
  static final NumberFormat _inrWhole = NumberFormat.currency(
    locale: AppConstants.defaultLocaleCode,
    symbol: AppConstants.currencySymbol,
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimal = NumberFormat.currency(
    locale: AppConstants.defaultLocaleCode,
    symbol: AppConstants.currencySymbol,
    decimalDigits: 2,
  );

  static final DateFormat _shortDate = DateFormat('dd MMM yyyy');
  static final DateFormat _timeOnly = DateFormat('hh:mm a');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');

  static String currency(num amount, {bool showDecimals = false}) {
    if (showDecimals && amount % 1 != 0) {
      return _inrDecimal.format(amount);
    }
    return _inrWhole.format(amount.round());
  }

  static String compactCurrency(num amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 10000000) {
      return '$sign${AppConstants.currencySymbol}${(abs / 10000000).toStringAsFixed(2)}Cr';
    }
    if (abs >= 100000) {
      return '$sign${AppConstants.currencySymbol}${(abs / 100000).toStringAsFixed(2)}L';
    }
    if (abs >= 1000) {
      return '$sign${AppConstants.currencySymbol}${(abs / 1000).toStringAsFixed(1)}K';
    }
    return currency(amount);
  }

  static String phone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'[^\d]'), '');
    final ten =
        digits.startsWith('91') && digits.length == 12 ? digits.substring(2) : digits;
    if (ten.length == 10) {
      return '+91 ${ten.substring(0, 5)} ${ten.substring(5)}';
    }
    return rawPhone;
  }

  static String percentage(double ratio) {
    final clamped = ratio.clamp(0.0, 1.0);
    return '${(clamped * 100).round()}%';
  }

  static String date(DateTime value) => _shortDate.format(value);

  static String monthYear(DateTime value) => _monthYear.format(value);

  static String relativeDateTime(DateTime value, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final target = DateTime(value.year, value.month, value.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) {
      return 'Today, ${_timeOnly.format(value)}';
    }
    if (diffDays == 1) {
      return 'Yesterday, ${_timeOnly.format(value)}';
    }
    return '${_shortDate.format(value)}, ${_timeOnly.format(value)}';
  }
}
