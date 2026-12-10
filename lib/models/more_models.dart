import 'package:flutter/material.dart';

/// The signed-in user's profile shown on the profile (More) screen.
class MoreProfile {
  final String name;
  final String email;
  final String employeeId;

  const MoreProfile({
    required this.name,
    required this.email,
    required this.employeeId,
  });
}

/// One small fact about the system, shown as a chip in the About card.
class PerfItem {
  final IconData icon;
  final String label;

  const PerfItem({required this.icon, required this.label});
}

/// One row in "Notifications".
class NotificationPref {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;

  const NotificationPref({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
  });
}

/// All the data shown on the profile (More) screen.
class MoreData {
  final MoreProfile profile;
  final List<PerfItem> performance;
  final List<NotificationPref> notifications;
  final String version; // "1.0.0"
  final String versionNote;

  const MoreData({
    required this.profile,
    required this.performance,
    required this.notifications,
    required this.version,
    required this.versionNote,
  });
}
