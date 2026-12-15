import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/network/post_request.dart';
import '../models/area_rainfall.dart';
import '../models/geo_point.dart';
import '../models/geo_shape.dart';
import '../models/rain_area.dart';
import 'geojson_service.dart';

/// Small child functions over the shared network layer for the rainfall
/// forecast of a basin or a catchment (Rain & stations tab).

/// True when this app's backend can work out an area's rainfall.
bool get hasAreaRainfall =>
    activeConfig.api.endpoints.containsKey('areaRainfall');

/// Asks the backend for the rainfall of [model] (e.g. 'gfs') over [area].
/// POST /wms/forecast/zonal-stats. Returns null when it could not be read.
Future<AreaRainfall?> fetchAreaRainfall(RainArea area, String model) async {
  final result = await postRequest(
    activeConfig.api.path('areaRainfall'),
    body: {
      'provider': model,
      'variable': 'rainfall',
      'geojson': area.toGeoJson(),
    },
  );
  if (!result.ok) return null;
  return AreaRainfall.fromJson(result.data, knownAreaKm2: area.knownAreaKm2);
}

// The catchment area files, read once and kept (by path). The download is
// kept too, so two taps in a row do not download the file twice.
final Map<String, Future<List<GeoShape>?>> _areaFiles = {};

Future<List<GeoShape>?> _areasIn(String path) {
  return _areaFiles.putIfAbsent(path, () async {
    final result = await fetchGeoJsonLayer(path);
    if (!result.ok) {
      _areaFiles.remove(path); // try again next time
      return null;
    }
    return parseGeoShapes(result.data);
  });
}

/// Starts downloading a point layer's catchment areas early (the file is
/// large), so a tap on a point opens its card without a long wait.
void preloadCatchmentAreas(MapLayerConfig layer) {
  if (layer.rainfallAreaPath.isNotEmpty) _areasIn(layer.rainfallAreaPath);
}

/// The catchment that drains to a tapped point of [layer]: the area in the
/// layer's area file whose match field equals the point's. Null = none.
Future<RainArea?> findCatchmentOfPoint(
  MapLayerConfig layer,
  GeoPoint point,
) async {
  final path = layer.rainfallAreaPath;
  if (path.isEmpty) return null;
  final shapes = await _areasIn(path);
  if (shapes == null) return null;
  final field = layer.rainfallMatchField;
  final key = '${point.props[field] ?? ''}'.trim();
  if (key.isEmpty) return null;
  final parts = [
    for (final s in shapes)
      if ('${s.props[field] ?? ''}'.trim() == key) s,
  ];
  if (parts.isEmpty) return null;
  return RainArea(name: point.name, parts: parts);
}
