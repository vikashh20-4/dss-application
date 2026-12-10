/// One point in a weather forecast time-series (one timestamp).
///
/// The backend `/wms/forecast` proxy returns a list of these under `data`.
/// Any field can be missing, so every value is nullable.
class WeatherPoint {
  final DateTime? time;
  final double? rainfall; // mm
  final double? temperature; // °C
  final double? humidity; // %
  final double? windSpeed; // km/h

  const WeatherPoint({
    this.time,
    this.rainfall,
    this.temperature,
    this.humidity,
    this.windSpeed,
  });

  /// Builds a point from one item of the proxy's `data` list.
  factory WeatherPoint.fromJson(Map<String, dynamic> json) {
    return WeatherPoint(
      time: _toDate(json['datetime'] ?? json['time'] ?? json['timestamp']),
      rainfall: _toDouble(json['rainfall'] ?? json['precipitation']),
      temperature: _toDouble(json['temperature'] ?? json['temp']),
      humidity: _toDouble(json['humidity']),
      windSpeed: _toDouble(json['wind_speed'] ?? json['windSpeed']),
    );
  }

  /// Reads any number-ish value into a double, or null.
  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  /// Reads an ISO date string into a DateTime, or null.
  static DateTime? _toDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
