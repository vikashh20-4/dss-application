import 'package:flutter/material.dart';

/// The icon and colour used for a kind of station.
class StationStyle {
  final IconData icon;
  final Color color;

  const StationStyle(this.icon, this.color);
}

/// Splits a combined type like "AWLG-Dam+Gate" into its parts.
List<String> stationTypeParts(String type) {
  return [
    for (final part in type.split('+'))
      if (part.trim().isNotEmpty) part.trim(),
  ];
}

/// Picks the icon and colour from the FIRST part of the type, so a station
/// like "ARS+AWLG-River" is shown as a rain gauge.
StationStyle stationStyleFor(String type) {
  final parts = stationTypeParts(type);
  final first = parts.isEmpty ? '' : parts.first.toLowerCase();

  if (first.contains('dam')) {
    return const StationStyle(Icons.water_rounded, Color(0xFF1FA596)); // teal
  }
  if (first.contains('river')) {
    return const StationStyle(Icons.waves_rounded, Color(0xFF6366F1)); // indigo
  }
  if (first.contains('gate')) {
    return const StationStyle(Icons.sensor_door_rounded, Color(0xFFE07E2F));
  }
  if (first.contains('aws')) {
    return const StationStyle(Icons.cloud_rounded, Color(0xFF8B5CF6)); // violet
  }
  if (first.contains('pan')) {
    return const StationStyle(Icons.thermostat_rounded, Color(0xFFEF5B5B));
  }
  if (first.contains('ars')) {
    return const StationStyle(
        Icons.water_drop_rounded, Color(0xFF0E7FD6)); // brand blue
  }
  return const StationStyle(Icons.sensors_rounded, Color(0xFF4D6E86));
}
