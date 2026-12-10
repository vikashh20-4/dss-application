/// One forecast reading for a forecasting station.
///
/// From `GET /station-forecast-data/?station_name=...`, response shape:
/// `{ status, count, data: [ { reading_datetime, value, station_name,
///    station_type } ] }`.
class StationForecastRecord {
  final DateTime? time;
  final double? value; // flow rate (m³/s)
  final String stationName;
  final String stationType;

  const StationForecastRecord({
    required this.time,
    required this.value,
    required this.stationName,
    required this.stationType,
  });

  factory StationForecastRecord.fromJson(Map<String, dynamic> json) {
    return StationForecastRecord(
      time: _toDate(json['reading_datetime'] ?? json['timestamp']),
      value: _toDouble(json['value']),
      stationName: '${json['station_name'] ?? ''}',
      stationType: '${json['station_type'] ?? ''}',
    );
  }

  static DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }

  static double? _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }
}

/// Turns the forecast response into a sorted list of records (oldest first).
List<StationForecastRecord> parseStationForecast(dynamic data) {
  if (data is! Map || data['data'] is! List) return const [];
  final list = <StationForecastRecord>[
    for (final r in data['data'] as List)
      if (r is Map)
        StationForecastRecord.fromJson(Map<String, dynamic>.from(r)),
  ];
  list.sort((a, b) {
    final at = a.time, bt = b.time;
    if (at == null || bt == null) return 0;
    return at.compareTo(bt);
  });
  return list;
}
