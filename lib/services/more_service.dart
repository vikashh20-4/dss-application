import 'package:flutter/material.dart';
import '../models/more_models.dart';

/// Sample profile-screen data, used until the real backend is connected.
MoreData sampleMore() {
  return const MoreData(
    profile: MoreProfile(
      name: 'Admin',
      email: 'admin@famsds.com',
      employeeId: 'ADMIN-001',
    ),
    performance: [
      PerfItem(icon: Icons.layers_rounded, label: '31+ Data Layers'),
      PerfItem(icon: Icons.grid_view_rounded, label: '30m Resolution'),
      PerfItem(icon: Icons.sensors_rounded, label: 'Live Real-Time'),
    ],
    notifications: [
      NotificationPref(
        icon: Icons.warning_amber_rounded,
        title: 'Critical Alerts',
        subtitle: 'Immediate push notifications for flood risks',
        enabled: true,
      ),
      NotificationPref(
        icon: Icons.insights_rounded,
        title: 'Daily Summaries',
        subtitle: 'Morning report of station telemetry',
        enabled: false,
      ),
    ],
    version: '1.0.0',
    versionNote: 'Current release of Nashik DSS.',
  );
}
