import '../config/active_config.dart';
import '../core/network/get_request.dart';
import '../models/api_result.dart';
import '../models/station.dart';

/// Loads the full station roster (GeoJSON) from the backend.
/// GET /rtdas-stations/  (open endpoint, no token needed).
Future<ApiResult> fetchStations() {
  return getRequest(activeConfig.api.path('stationsRoster'));
}

/// Turns the GeoJSON response into a list of [Station]s.
List<Station> parseStations(dynamic data) {
  if (data is Map && data['features'] is List) {
    final features = data['features'] as List;
    return [
      for (final f in features)
        if (f is Map) Station.fromFeature(Map<String, dynamic>.from(f)),
    ];
  }
  return const [];
}

/// Loads the forecast time-series for one station (needs a login token).
/// GET /station-forecast-data/?station_name=...
Future<ApiResult> fetchStationForecast(String stationName) {
  return getRequest(
    activeConfig.api.path('stationForecast'),
    query: {'station_name': stationName},
  );
}
