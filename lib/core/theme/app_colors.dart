import 'package:flutter/material.dart';

/// All the colors used in the app.
///
/// These values come straight from the Figma design (exact hex codes).
/// Use these names instead of typing colors inside screens, so the whole
/// app stays consistent. If a color could ever differ between Cocon and
/// Nasik, it is also exposed through config (see [ThemeConfig]); the values
/// here are the shared defaults both apps use.
class AppColors {
  AppColors._(); // Private: this class is only a holder for constants.

  // --- Brand navy ---
  /// Main brand color: primary buttons, selected items, checkboxes, title ink.
  static const Color primary = Color(0xFF091426);

  /// Slightly lighter navy used on the login button and the avatar circle.
  static const Color primaryVariant = Color(0xFF1E293B);

  // --- Accent (mint green) ---
  /// Active nav pill and selected highlights.
  static const Color accent = Color(0xFF6CF8BB);

  /// Green text that sits on or near the accent (e.g. the active "Map" label).
  static const Color accentDark = Color(0xFF00714D);

  /// 10% mint — the soft background of a selected card.
  static const Color accentSoft = Color(0x1A6CF8BB);

  // --- Text ---
  /// Main headings and list titles.
  static const Color textPrimary = Color(0xFF1B1B1D);

  /// Body text, field labels and descriptions.
  static const Color textSecondary = Color(0xFF45474C);

  /// Placeholder / hint text inside inputs.
  static const Color textMuted = Color(0xFF6B7280);

  // --- Lines & borders ---
  /// Card, input and divider lines.
  static const Color border = Color(0xFFC5C6CD);

  /// Stronger line: unchecked box/radio and outlined buttons.
  static const Color borderStrong = Color(0xFF75777D);

  // --- Surfaces ---
  /// Cards, bottom sheets and the main content area.
  static const Color surface = Color(0xFFFFFFFF);

  /// Inputs, tiles, the header bar and the bottom nav bar.
  static const Color surfaceMuted = Color(0xFFFBF8FA);

  /// The empty map area.
  static const Color mapBackground = Color(0xFFF0EDEF);

  // --- Status ---
  /// Critical alerts. (Approximate — refine from the Alerts screen later.)
  static const Color danger = Color(0xFFD92D20);

  /// Success / healthy state.
  static const Color success = accentDark;

  // --- On-colors (text/icon placed on top of a filled color) ---
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onAccent = accentDark;

  // --- Map markers (station pins) ---
  static const Color markerCritical = Color(0xFFBA1A1A); // red
  static const Color markerNormal = Color(0xFF006C49); // green
  static const Color markerModerate = Color(0xFF3C2300); // dark amber

  // --- Forecast location badges (same colours as the web portal) ---
  static const Color stationDam = Color(0xFF003057); // navy circle
  static const Color stationGauge = Color(0xFF0E7490); // teal square

  /// The empty map canvas colour.
  static const Color mapCanvas = Color(0xFFF5F3F4);

  // --- Dashboard dark cards ---
  /// Background of the dark stat cards and dark sections.
  static const Color surfaceDark = Color(0xFF0C1D31);

  /// Inner tile sitting on a dark card (slightly lighter).
  static const Color surfaceDarkTile = Color(0xFF17293D);

  /// Muted text/icon on a dark background.
  static const Color onDarkMuted = Color(0xFF93A1AF);

  /// Amber accent (warning / at-risk).
  static const Color warning = Color(0xFFF5A623);

  /// Blue accent (informational).
  static const Color info = Color(0xFF2563EB);

  /// Soft red background for the "alerts active" pill.
  static const Color dangerSoft = Color(0xFFFBE9E9);

  // --- Web login (modern dark hero) ---
  // These are used only by the login page's dark, "glass" look.
  /// Top of the background gradient.
  static const Color loginBgTop = Color(0xFF0B1A1C);

  /// Bottom of the background gradient.
  static const Color loginBgBottom = Color(0xFF0A2733);

  /// Bright action green: buttons, check marks, status dot.
  static const Color emerald = Color(0xFF22C55E);

  /// Darker green for the button's pressed / gradient end.
  static const Color emeraldDark = Color(0xFF16A34A);

  /// Frosted card and pill fill (~8% white).
  static const Color glassSurface = Color(0x14FFFFFF);

  /// Frosted card and pill border (~16% white).
  static const Color glassBorder = Color(0x29FFFFFF);

  /// Input background inside the dark card (~28% black).
  static const Color glassInput = Color(0x47000000);

  /// Soft green-grey body text on the dark background.
  static const Color loginTextMuted = Color(0xFF9FB2AD);

  /// Feature chip fill and border (emerald at low opacity).
  static const Color featureFill = Color(0x1422C55E);
  static const Color featureBorder = Color(0x3322C55E);

  // --- FAMS brand (taken from famsds.com) ---
  // The calm, editorial look of the FAMS website: a pale blue-grey canvas,
  // deep navy ink and a single blue accent. Used by the premium login screen.

  /// Page background on light screens.
  static const Color brandCanvas = Color(0xFFEEF6FA);

  /// Deep navy: headings, the login hero and the primary button.
  static const Color brandNavy = Color(0xFF0B2540);

  /// Darkest navy, used at the edge of gradients.
  static const Color brandNavyDeep = Color(0xFF071A2E);

  /// A lighter navy for gradients.
  static const Color brandNavyLift = Color(0xFF123A5F);

  /// Secondary text on light backgrounds.
  static const Color brandInk = Color(0xFF3C5C74);

  /// Softer text / icons on light backgrounds.
  static const Color brandInkSoft = Color(0xFF4D6E86);

  /// Hairline borders on light backgrounds.
  static const Color brandLine = Color(0xFFD3E0EA);

  /// The one accent colour: focus rings, links, glows.
  static const Color brandBlue = Color(0xFF0E7FD6);

  /// A light sky blue used for highlights on the navy hero.
  static const Color brandSky = Color(0xFF9FD6FF);

  /// Teal used only in the logo gradient (blue to teal, like the app icon).
  static const Color brandTeal = Color(0xFF1FA596);
}
