import '../config/active_config.dart';
import '../models/geo_point.dart';
import 'geojson_service.dart';

/// Real data for the Home screen, all from live endpoints.
///
/// The station roster (`/rtdas-stations/`, open) gives the total count, the
/// per-type distribution and the RTDAS map points in one call. Forecasting
/// points come from the forecasting-stations GeoJSON (needs login, so it may
/// be empty when signed out).
class HomeSummary {
  final bool ok;
  final String? error;
  final int totalStations;
  final List<MapEntry<String, int>> typeCounts; // sorted, most common first
  final List<GeoPoint> rtdasPoints;
  final List<GeoPoint> forecastPoints;

  const HomeSummary({
    required this.ok,
    this.error,
    this.totalStations = 0,
    this.typeCounts = const [],
    this.rtdasPoints = const [],
    this.forecastPoints = const [],
  });
}

/// Loads everything the Home screen shows.
Future<HomeSummary> loadHomeSummary() async {
  final roster = await fetchGeoJsonLayer(activeConfig.api.path('stationsRoster'));
  if (!roster.ok) {
    return HomeSummary(ok: false, error: roster.error ?? 'Could not load data.');
  }

  final rtdas = parseGeoPoints(roster.data);

  // Forecasting points are behind login; show them if we can, else skip.
  var forecast = const <GeoPoint>[];
  final fc = await fetchGeoJsonLayer(activeConfig.api.path('forecastStations'));
  if (fc.ok) forecast = parseGeoPoints(fc.data);

  // Count stations by type for the distribution section.
  final counts = <String, int>{};
  for (final p in rtdas) {
    final t = (p.props['station_type'] ??
            p.props['type'] ??
            p.props['normalized_type'] ??
            'Other')
        .toString();
    final key = t.isEmpty ? 'Other' : t;
    counts[key] = (counts[key] ?? 0) + 1;
  }
  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  return HomeSummary(
    ok: true,
    totalStations: rtdas.length,
    typeCounts: sorted,
    rtdasPoints: rtdas,
    forecastPoints: forecast,
  );
}
