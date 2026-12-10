import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_text_styles.dart';

/// Builds the LIGHT theme for the app.
///
/// It reads the brand colors from [config] so Cocon and Nasik can differ,
/// but by default both use the same design colors.
ThemeData buildLightTheme(AppConfig config) {
  final ColorScheme scheme = ColorScheme.light(
    primary: config.theme.primary,
    onPrimary: AppColors.onPrimary,
    secondary: config.theme.accent,
    onSecondary: AppColors.accentDark,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    error: AppColors.danger,
    onError: Colors.white,
    outline: AppColors.border,
  );
  return _baseTheme(scheme, config.theme.primary);
}

/// Builds the DARK theme. Kept simple for now; refine when the dark
/// screens are finalised.
ThemeData buildDarkTheme(AppConfig config) {
  final ColorScheme scheme = ColorScheme.dark(
    primary: config.theme.accent,
    onPrimary: AppColors.primary,
    secondary: config.theme.accent,
    onSecondary: AppColors.primary,
    surface: const Color(0xFF14161A),
    onSurface: Colors.white,
    error: AppColors.danger,
    onError: Colors.white,
  );
  return _baseTheme(scheme, config.theme.primary);
}

/// Shared theme used by both light and dark, so we write the rules once.
ThemeData _baseTheme(ColorScheme scheme, Color primary) {
  final bool isLight = scheme.brightness == Brightness.light;
  final Color scaffoldBg = isLight ? AppColors.surface : scheme.surface;
  final Color fieldBg = isLight ? AppColors.surfaceMuted : Colors.white10;
  final Color barBg = isLight ? AppColors.surfaceMuted : scheme.surface;
  final Color barFg = isLight ? AppColors.primary : Colors.white;

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppTextStyles.fontFamily,
    scaffoldBackgroundColor: scaffoldBg,
    dividerColor: AppColors.border,
    appBarTheme: AppBarTheme(
      backgroundColor: barBg,
      foregroundColor: barFg,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: AppTextStyles.heading1.copyWith(color: barFg),
    ),
    textTheme: const TextTheme(
      displaySmall: AppTextStyles.display,
      headlineSmall: AppTextStyles.heading1,
      titleLarge: AppTextStyles.heading2,
      bodyLarge: AppTextStyles.bodyLarge,
      bodyMedium: AppTextStyles.body,
      bodySmall: AppTextStyles.bodySmall,
      labelSmall: AppTextStyles.label,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldBg,
      hintStyle: AppTextStyles.body.copyWith(color: AppColors.textMuted),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      border: _fieldBorder(AppColors.border),
      enabledBorder: _fieldBorder(AppColors.border),
      focusedBorder: _fieldBorder(primary, width: 1.5),
      errorBorder: _fieldBorder(AppColors.danger),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: AppColors.onPrimary,
        minimumSize: const Size(64, AppSizes.buttonHeight),
        elevation: 0,
        textStyle: AppTextStyles.button,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        minimumSize: const Size(64, AppSizes.buttonHeight),
        side: const BorderSide(color: AppColors.borderStrong),
        textStyle: AppTextStyles.button.copyWith(color: AppColors.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? primary
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(AppColors.onPrimary),
      side: const BorderSide(color: AppColors.borderStrong),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? primary
            : AppColors.borderStrong,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
  );
}

/// A rounded input border in one color — used for all the input states.
OutlineInputBorder _fieldBorder(Color color, {double width = 1}) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
    borderSide: BorderSide(color: color, width: width),
  );
}
