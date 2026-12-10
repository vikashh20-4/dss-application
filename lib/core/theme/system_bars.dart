import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// How the phone's status bar (top) and gesture bar (bottom) look.
///
/// The app draws edge to edge: our navy header runs behind the status bar, and
/// the page runs behind the gesture bar. So both bars must be see-through, with
/// light icons on the dark header at the top and dark icons on the pale page at
/// the bottom. Every screen uses this one style, so none of them can paint a
/// solid black bar by accident (the plain `SystemUiOverlayStyle.light` does).
const SystemUiOverlayStyle appSystemBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light, // Android
  statusBarBrightness: Brightness.dark, // iOS
  systemStatusBarContrastEnforced: false,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarContrastEnforced: false,
);
