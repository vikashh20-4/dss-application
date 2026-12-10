import '../config/active_config.dart';
import '../core/network/api_env.dart';
import '../core/network/api_headers.dart';
import '../core/network/get_request.dart';
import '../core/network/post_request.dart';
import '../models/api_result.dart';
import '../models/weather.dart';

/// Weather forecasting, always through the backend proxy (`/wms/...`).
///
/// The app never talks to the weather service directly — the backend does
/// that. These are small child functions over the shared network layer.

/// The rainfall overlay runs on a 3-hour forecast clock. This rounds a time
/// UP to the next 3-hour step (UTC), matching the tiles the proxy serves.
DateTime nearest3HourForecastTime([DateTime? from]) {
  final now = (from ?? DateTime.now()).toUtc();
  // Drop minutes/seconds, then move up to the next multiple of 3 hours.
  var hour = now.hour;
  final onStep = hour % 3 == 0 &&
      now.minute == 0 &&
      now.second == 0 &&
      now.millisecond == 0;
  if (!onStep) {
    hour = ((hour ~/ 3) + 1) * 3;
  }
  return DateTime.utc(now.year, now.month, now.day).add(Duration(hours: hour));
}

/// Builds the rainfall tile URL template for flutter_map.
///
/// {provider}, {layer} and the time are filled in here; {z}/{x}/{y} are left
/// as placeholders for the map to replace per tile.
String rainfallTileUrlTemplate(DateTime time) {
  final weather = activeConfig.weather;
  final path = activeConfig.api
      .path('wmsRainfallTiles')
      .replaceAll('{provider}', weather.provider)
      .replaceAll('{layer}', weather.rainfallLayer);
  final full = ApiEnv.url(path); // keeps {z}/{x}/{y}
  final timeParam = Uri.encodeQueryComponent(time.toIso8601String());
  return '$full?time=$timeParam';
}

/// Headers for the rainfall tiles (adds the Bearer token when signed in).
Map<String, String> rainfallTileHeaders() {
  final token = ApiHeaders.token;
  if (token != null && token.isNotEmpty) {
    return {'Authorization': 'Bearer $token'};
  }
  return const {};
}

/// Asks the proxy for the latest forecast time the weather model has, so the
/// overlay never requests tiles that do not exist yet. Returns null on failure.
Future<DateTime?> fetchLatestWeatherTime() async {
  final result = await getRequest(
    activeConfig.api.path('wmsLatestTime'),
    query: {'provider': activeConfig.weather.provider},
  );
  if (!result.ok) return null;
  final data = result.data;
  if (data is Map && data['latest_time'] != null) {
    return DateTime.tryParse(data['latest_time'].toString());
  }
  return null;
}

/// Gets the point forecast for a map location, via `POST /wms/forecast`.
///
/// The window is built around [anchor] — the newest time the model actually
/// has (from [fetchLatestWeatherTime]). Anchoring to the latest time means we
/// still get data even when the dataset is behind "now"; without an anchor we
/// fall back to the current time. Returns the raw [ApiResult] so the caller
/// can tell "service down" from "no data".
Future<ApiResult> fetchPointForecast(
  double lat,
  double lng, {
  DateTime? anchor,
  Duration back = const Duration(days: 3),
  Duration forward = const Duration(days: 3),
}) {
  final base = (anchor ?? DateTime.now()).toUtc();
  final start = base.subtract(back).toIso8601String();
  final end = base.add(forward).toIso8601String();
  return postRequest(
    activeConfig.api.path('wmsForecast'),
    body: {
      'provider': activeConfig.weather.provider,
      'operation': 'forecast',
      'location': {'latitude': lat, 'longitude': lng},
      'variables': ['temperature', 'humidity', 'wind_speed', 'rainfall'],
      'time': {'start': start, 'end': end},
      'options': {'units': 'metric', 'timezone': 'Asia/Kolkata'},
    },
  );
}

/// Turns the `/wms/forecast` response into a list of [WeatherPoint]s.
///
/// When [focus] is given, the point whose time is nearest to it is moved to the
/// front, so the UI can show it as the "current" conditions.
List<WeatherPoint> parsePointForecast(dynamic data, {DateTime? focus}) {
  if (data is! Map || data['data'] is! List) return const [];
  final list = data['data'] as List;
  final points = <WeatherPoint>[
    for (final item in list)
      if (item is Map) WeatherPoint.fromJson(Map<String, dynamic>.from(item)),
  ];
  if (focus != null && points.length > 1) {
    _bringNearestToFront(points, focus.toUtc());
  }
  return points;
}

/// Moves the point closest in time to [focus] to the start of the list.
void _bringNearestToFront(List<WeatherPoint> points, DateTime focus) {
  int bestIndex = 0;
  int? bestGap;
  for (var i = 0; i < points.length; i++) {
    final time = points[i].time;
    if (time == null) continue;
    final gap = (time.toUtc().difference(focus)).inMinutes.abs();
    if (bestGap == null || gap < bestGap) {
      bestGap = gap;
      bestIndex = i;
    }
  }
  if (bestIndex != 0) {
    final chosen = points.removeAt(bestIndex);
    points.insert(0, chosen);
  }
}
