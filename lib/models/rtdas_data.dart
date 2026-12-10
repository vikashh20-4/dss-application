import 'package:flutter/material.dart';

/// One RTDAS observation response from the backend.
///
/// The backend returns a wide, dynamic set of columns that varies by station
/// type (water level, rainfall, gate, battery, ...), so we keep the rows as
/// plain maps and describe each column with [RtdasParam].
///
/// Shape (both `/latest` and `/historical`):
/// `{ status, station:{station_id, station_name, station_type},
///    target_table, timestamp_column, count, data }`
/// where `data` is one object for `/latest` and a list for `/historical`.
class RtdasData {
  final bool status;
  final String stationId;
  final String stationName;
  final String stationType;
  final String targetTable;
  final String timestampColumn;
  final List<Map<String, dynamic>> rows;

  const RtdasData({
    required this.status,
    required this.stationId,
    required this.stationName,
    required this.stationType,
    required this.targetTable,
    required this.timestampColumn,
    required this.rows,
  });

  factory RtdasData.fromJson(dynamic json) {
    final map = json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{};
    final station = map['station'] is Map
        ? Map<String, dynamic>.from(map['station'])
        : <String, dynamic>{};

    final rawData = map['data'];
    final rows = <Map<String, dynamic>>[];
    if (rawData is List) {
      for (final r in rawData) {
        if (r is Map) rows.add(Map<String, dynamic>.from(r));
      }
    } else if (rawData is Map) {
      rows.add(Map<String, dynamic>.from(rawData));
    }

    return RtdasData(
      status: map['status'] == true,
      stationId: '${station['station_id'] ?? ''}',
      stationName: '${station['station_name'] ?? ''}',
      stationType: '${station['station_type'] ?? ''}',
      targetTable: '${map['target_table'] ?? ''}',
      timestampColumn: '${map['timestamp_column'] ?? ''}',
      rows: rows,
    );
  }

  bool get isEmpty => rows.isEmpty;

  /// The newest row (last by timestamp order the backend returns).
  Map<String, dynamic>? get latestRow => rows.isEmpty ? null : rows.last;

  /// The name of the column that holds the reading time, trying the backend's
  /// declared column first, then common fallbacks.
  String resolveTimeColumn() {
    final candidates = [
      if (timestampColumn.isNotEmpty) timestampColumn,
      'reading_time',
      'reading_date_time',
      'observation_time',
      'timestamp',
      'date_time',
      'recorded_at',
      'date',
      'created_at',
    ];
    final keys = rows.isEmpty ? const <String>[] : rows.first.keys;
    for (final c in candidates) {
      if (keys.contains(c)) return c;
    }
    return timestampColumn;
  }

  /// The numeric, chartable parameter columns present in the data (excludes
  /// the time column and bookkeeping columns).
  List<String> parameterColumns() {
    if (rows.isEmpty) return const [];
    final timeCol = resolveTimeColumn();
    final result = <String>[];
    for (final key in rows.first.keys) {
      if (key == timeCol) continue;
      if (RtdasParam.isExcluded(key)) continue;
      // keep columns that have at least one real numeric reading
      final hasNumber = rows.any((r) => rtdasReading(r[key]) != null);
      if (hasNumber) result.add(key);
    }
    return result;
  }
}

/// Label, unit and color for one RTDAS column, derived from its key.
/// Mirrors the portal's `getParamLabelAndUnit` + `PARAM_COLORS`.
class RtdasParam {
  final String key;
  final String label;
  final String unit;
  final Color color;

  const RtdasParam({
    required this.key,
    required this.label,
    required this.unit,
    required this.color,
  });

  /// Columns that are never shown as data.
  static bool isExcluded(String key) {
    final k = key.toLowerCase();
    return k.startsWith('csv_col') ||
        k == 'id' ||
        k == 'station_id' ||
        k == 'created_at';
  }

  static const List<Color> _fallback = [
    Color(0xFF2563EB),
    Color(0xFF059669),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFFD946EF),
    Color(0xFF14B8A6),
    Color(0xFFEC4899),
    Color(0xFF6366F1),
    Color(0xFF84CC16),
    Color(0xFFF97316),
    Color(0xFFEAB308),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
  ];

  /// Builds the descriptor for a column, picking a stable color per index
  /// for anything we don't specially recognise.
  factory RtdasParam.of(String key, int index) {
    final k = key.toLowerCase();
    String label = _titleCase(key);
    String unit = '';
    Color? color;

    if (k.contains('water_level') || k.contains('stage')) {
      label = 'Water Level';
      unit = 'm';
      color = const Color(0xFF2563EB);
    } else if (k.contains('cumulative') && k.contains('rain')) {
      label = 'Cumulative Rainfall';
      unit = 'mm';
      color = const Color(0xFF84CC16);
    } else if (k.contains('daily') && k.contains('rain')) {
      label = 'Daily Rainfall';
      unit = 'mm';
      color = const Color(0xFF10B981);
    } else if (k.contains('hourly') && k.contains('rain')) {
      label = 'Hourly Rainfall';
      unit = 'mm';
      color = const Color(0xFF06B6D4);
    } else if (k.contains('rain')) {
      label = 'Rainfall';
      unit = 'mm';
      color = const Color(0xFF059669);
    } else if (k.contains('gate')) {
      // "gate_3" -> "Gate 3"
      final number = RegExp(r'(\d+)').firstMatch(k)?.group(1);
      label = number == null ? 'Gate Opening' : 'Gate $number';
      unit = 'm';
      color = const Color(0xFF0EA5E9);
    } else if (k.contains('temp')) {
      label = 'Temperature';
      unit = '°C';
      color = const Color(0xFFEF4444);
    } else if (k.contains('humid')) {
      label = 'Humidity';
      unit = '%';
      color = const Color(0xFF8B5CF6);
    } else if (k.contains('volt') || k.contains('battery')) {
      label = 'Battery Voltage';
      unit = 'V';
      color = const Color(0xFFF59E0B);
    } else if (k.contains('wind_dir') || k.contains('wind_direction')) {
      label = 'Wind Direction';
      unit = '°';
      color = const Color(0xFFF97316);
    } else if (k.contains('wind') || k.contains('speed')) {
      label = 'Wind Speed';
      unit = 'm/s';
      color = const Color(0xFFEC4899);
    } else if (k.contains('solar')) {
      label = 'Solar Radiation';
      unit = 'W/m²';
      color = const Color(0xFFEAB308);
    } else if (k.contains('discharge') || k.contains('flow')) {
      label = 'Discharge';
      unit = 'm³/s';
      color = const Color(0xFF14B8A6);
    } else if (k.contains('pressure') || k.contains('barometer') || k.contains('atm')) {
      label = 'Pressure';
      unit = 'hPa';
      color = const Color(0xFF6366F1);
    }

    color ??= _fallback[index % _fallback.length];
    return RtdasParam(key: key, label: label, unit: unit, color: color);
  }

  String get labelWithUnit => unit.isEmpty ? label : '$label ($unit)';

  /// How many decimals to show: rainfall to 1, everything else to 2.
  int get decimals => isRainKey(key) ? 1 : 2;

  /// True for the gate-opening columns (gate_1, gate_2, ...).
  static bool isGateKey(String key) => key.toLowerCase().startsWith('gate');

  /// True for rainfall columns (hourly, daily, ...).
  static bool isRainKey(String key) => key.toLowerCase().contains('rain');

  static String _titleCase(String raw) {
    return raw
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}

/// Parses any value to a double, or null if it isn't a number.
double? _asNum(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

/// Public helper so screens share the same number parsing.
double? rtdasNum(dynamic v) => _asNum(v);

/// A real sensor reading, or null. The backend stores "-99.999" (and similar)
/// when a sensor gave no reading; those are skipped so they never reach a
/// chart or a statistic.
double? rtdasReading(dynamic v) {
  final n = _asNum(v);
  if (n == null || n <= -90) return null;
  return n;
}
