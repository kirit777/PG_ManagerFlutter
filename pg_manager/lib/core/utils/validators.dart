abstract final class AppValidators {
  static String? requiredField(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }

  static String? email(String? value, {bool isRequired = true}) {
    if (value == null || value.trim().isEmpty) {
      return isRequired ? 'Email address is required.' : null;
    }
    final regex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');
    if (!regex.hasMatch(value.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? mobileNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Mobile number is required.';
    }
    final normalized = extractTenDigitMobile(value);
    if (normalized == null) {
      return 'Enter a valid 10-digit mobile number.';
    }
    return null;
  }

  static String? extractTenDigitMobile(String value) {
    final digits = value.replaceAll(RegExp(r'[^\d]'), '');
    final tenDigits =
        digits.startsWith('91') && digits.length == 12 ? digits.substring(2) : digits;
    if (RegExp(r'^[6-9]\d{9}$').hasMatch(tenDigits)) {
      return tenDigits;
    }
    return null;
  }

  static String normalizeIndianMobile(String value) {
    final tenDigits = extractTenDigitMobile(value);
    if (tenDigits != null) {
      return '+91$tenDigits';
    }
    return value.trim();
  }

  static String? otpCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter the 6-digit OTP.';
    }
    if (!RegExp(r'^\d{6}$').hasMatch(value.trim())) {
      return 'OTP must be 6 digits.';
    }
    return null;
  }

  static String? positiveAmount(
    String? value, {
    String fieldName = 'Amount',
    bool allowZero = false,
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    final parsed = double.tryParse(value.trim().replaceAll(',', ''));
    if (parsed == null) {
      return 'Enter a valid numeric amount.';
    }
    if (allowZero ? parsed < 0 : parsed <= 0) {
      return allowZero
          ? '$fieldName cannot be negative.'
          : '$fieldName must be greater than zero.';
    }
    return null;
  }
}
