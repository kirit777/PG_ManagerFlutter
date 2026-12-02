import 'package:flutter/material.dart';

abstract final class AppColors {
  // Brand Violet Palette
  static const Color primary = Color(0xFF7047D7);
  static const Color secondary = Color(0xFF8B68EA);
  static const Color softPurple = Color(0xFFF1ECFC);
  static const Color primaryDarkMode = Color(0xFF8B68EA);
  static const Color softPurpleDarkMode = Color(0xFF261E3D);

  // Light Surfaces & Backgrounds
  static const Color backgroundLight = Color(0xFFF8F9FC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE9E8EF);

  // Dark Surfaces & Backgrounds
  static const Color backgroundDark = Color(0xFF111118);
  static const Color surfaceDark = Color(0xFF1A1A24);
  static const Color borderDark = Color(0xFF2C2C3A);

  // Typography Colors
  static const Color textPrimaryLight = Color(0xFF191923);
  static const Color textSecondaryLight = Color(0xFF777787);
  static const Color textPrimaryDark = Color(0xFFF4F4F8);
  static const Color textSecondaryDark = Color(0xFFA0A0B2);

  // Semantic Status Colors
  static const Color success = Color(0xFF279B62);
  static const Color successSoftLight = Color(0xFFEAF7F0);
  static const Color successSoftDark = Color(0xFF162E23);

  static const Color warning = Color(0xFFE8A33C);
  static const Color warningSoftLight = Color(0xFFFDF4E7);
  static const Color warningSoftDark = Color(0xFF332614);

  static const Color error = Color(0xFFD94A52);
  static const Color errorSoftLight = Color(0xFFFCECEE);
  static const Color errorSoftDark = Color(0xFF34181B);
}

@immutable
class AppColorScheme extends ThemeExtension<AppColorScheme> {
  const AppColorScheme({
    required this.primary,
    required this.secondary,
    required this.softPurple,
    required this.background,
    required this.surface,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
  });

  final Color primary;
  final Color secondary;
  final Color softPurple;
  final Color background;
  final Color surface;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color error;
  final Color errorSoft;

  static const AppColorScheme light = AppColorScheme(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    softPurple: AppColors.softPurple,
    background: AppColors.backgroundLight,
    surface: AppColors.surfaceLight,
    border: AppColors.borderLight,
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    success: AppColors.success,
    successSoft: AppColors.successSoftLight,
    warning: AppColors.warning,
    warningSoft: AppColors.warningSoftLight,
    error: AppColors.error,
    errorSoft: AppColors.errorSoftLight,
  );

  static const AppColorScheme dark = AppColorScheme(
    primary: AppColors.primaryDarkMode,
    secondary: AppColors.secondary,
    softPurple: AppColors.softPurpleDarkMode,
    background: AppColors.backgroundDark,
    surface: AppColors.surfaceDark,
    border: AppColors.borderDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    success: AppColors.success,
    successSoft: AppColors.successSoftDark,
    warning: AppColors.warning,
    warningSoft: AppColors.warningSoftDark,
    error: AppColors.error,
    errorSoft: AppColors.errorSoftDark,
  );

  @override
  AppColorScheme copyWith({
    Color? primary,
    Color? secondary,
    Color? softPurple,
    Color? background,
    Color? surface,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? error,
    Color? errorSoft,
  }) {
    return AppColorScheme(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      softPurple: softPurple ?? this.softPurple,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
    );
  }

  @override
  AppColorScheme lerp(ThemeExtension<AppColorScheme>? other, double t) {
    if (other is! AppColorScheme) return this;
    return AppColorScheme(
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      secondary: Color.lerp(secondary, other.secondary, t) ?? secondary,
      softPurple: Color.lerp(softPurple, other.softPurple, t) ?? softPurple,
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      success: Color.lerp(success, other.success, t) ?? success,
      successSoft: Color.lerp(successSoft, other.successSoft, t) ?? successSoft,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t) ?? warningSoft,
      error: Color.lerp(error, other.error, t) ?? error,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t) ?? errorSoft,
    );
  }
}

extension AppColorsContextX on BuildContext {
  AppColorScheme get colors =>
      Theme.of(this).extension<AppColorScheme>() ?? AppColorScheme.light;
}