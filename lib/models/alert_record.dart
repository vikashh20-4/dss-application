import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';

/// How serious an alert is.
enum AlertSeverity { critical, warning, info }

/// The colour for a severity.
Color severityColor(AlertSeverity severity) {
  switch (severity) {
    case AlertSeverity.critical:
      return AppColors.danger;
    case AlertSeverity.warning:
      return AppColors.warning;
    case AlertSeverity.info:
      return AppColors.info;
  }
}

/// A darker version of the severity colour, for small text on a light tint
/// (the plain amber is too pale to read there).
Color severityTextColor(AlertSeverity severity) {
  switch (severity) {
    case AlertSeverity.critical:
      return AppColors.danger;
    case AlertSeverity.warning:
      return const Color(0xFF9A6200);
    case AlertSeverity.info:
      return AppColors.info;
  }
}

/// The icon for a severity.
IconData severityIcon(AlertSeverity severity) {
  switch (severity) {
    case AlertSeverity.critical:
      return Icons.error_outline;
    case AlertSeverity.warning:
      return Icons.warning_amber_rounded;
    case AlertSeverity.info:
      return Icons.info_outline;
  }
}

/// The label for a severity (from config, so both apps share the words).
String severityLabel(AlertSeverity severity, AlertsTexts texts) {
  switch (severity) {
    case AlertSeverity.critical:
      return texts.criticalLabel;
    case AlertSeverity.warning:
      return texts.warningLabel;
    case AlertSeverity.info:
      return texts.infoLabel;
  }
}

/// A single alert shown on the Alerts screen.
class AlertRecord {
  final AlertSeverity severity;
  final String title;
  final String station; // e.g. "Station S-22"
  final String time; // e.g. "2m ago"
  final String description;

  const AlertRecord({
    required this.severity,
    required this.title,
    required this.station,
    required this.time,
    required this.description,
  });
}
