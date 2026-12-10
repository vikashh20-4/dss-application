// Spacing, sizes and corner-radius values from the design.
//
// Using these names (instead of typing numbers everywhere) keeps the
// whole app consistent and easy to change in one place.

/// Gaps and padding.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16; // standard screen padding and gaps
  static const double lg = 24; // card padding and section gaps
  static const double xl = 32; // large gaps

  static const double screen = 16; // default page padding
  static const double card = 24; // padding inside cards / tiles
}

/// Corner radius values.
class AppRadius {
  AppRadius._();

  static const double sm = 4; // checkbox
  static const double md = 8; // inputs, buttons, cards
  static const double lg = 12; // bottom-sheet top corners
  static const double pill = 999; // circles / pills
}

/// Fixed heights used across the app.
class AppSizes {
  AppSizes._();

  static const double inputHeight = 48;
  static const double buttonHeight = 48;
  static const double appBarHeight = 64;
}
