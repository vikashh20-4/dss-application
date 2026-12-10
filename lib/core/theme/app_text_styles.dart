import 'package:flutter/material.dart';
import 'app_colors.dart';

/// The text styles from the design. The font is Inter (bundled in assets).
///
/// Note: Flutter's `height` is a multiplier, so we write it as
/// lineHeight / fontSize (both taken from Figma).
class AppTextStyles {
  AppTextStyles._();

  static const String fontFamily = 'Inter';

  /// Big page title, e.g. "Secure Access" (32 / 40).
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.32,
    color: AppColors.textPrimary,
  );

  /// App-bar / screen heading, e.g. "KIDC - Hydrology" (24 / 32).
  static const TextStyle heading1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );

  /// Section / bottom-sheet heading (20 / 28).
  static const TextStyle heading2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// List-item title / field value (16 / 24), strong color.
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// Normal body text (16 / 24) in the softer secondary color.
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Small body text (14 / 20).
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Small label (12 / 16) with a little letter spacing.
  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.6,
    color: AppColors.textSecondary,
  );

  /// Button text (16 / 20).
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    color: AppColors.onPrimary,
  );
}
