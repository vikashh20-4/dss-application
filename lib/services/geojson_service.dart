import '../core/network/get_request.dart';
import '../core/utm_to_lat_lng.dart';
import '../models/api_result.dart';
import '../models/geo_point.dart';

/// Loads a GeoJSON layer from the backend (any FeatureCollection endpoint,
/// e.g. the RTDAS roster or the forecasting-stations file). One small function
/// over the shared network layer. A file saved in UTM metres is turned into
/// longitude / latitude, so the map can draw it.
Future<ApiResult> fetchGeoJsonLayer(String path) async {
  final result = await getRequest(path);
  if (!result.ok || utmZoneOf(result.data) == null) return result;
  return ApiResult(
    ok: true,
    statusCode: result.statusCode,
    data: geoJsonInDegrees(result.data),
  );
}

/// Turns a GeoJSON FeatureCollection into a list of map points.
List<GeoPoint> parseGeoPoints(dynamic data) {
  if (data is! Map || data['features'] is! List) return const [];
  final features = data['features'] as List;
  return [
    for (final f in features)
      if (f is Map) ?GeoPoint.fromFeature(Map<String, dynamic>.from(f)),
  ];
}
