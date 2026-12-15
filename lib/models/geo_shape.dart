import 'package:latlong2/latlong.dart';

/// One area shape parsed from a GeoJSON feature (a catchment, a soil zone,
/// a basin, ...). [outline] is the outer edge; [holes] are any cut-outs.
/// A MultiPolygon feature becomes several GeoShapes, one per part.
class GeoShape {
  final List<LatLng> outline;
  final List<List<LatLng>> holes;
  final String name;
  final Map<String, dynamic> props; // the feature's GeoJSON properties

  const GeoShape({
    required this.outline,
    this.holes = const [],
    this.name = '',
    this.props = const {},
  });
}

/// Turns a GeoJSON FeatureCollection into area shapes.
/// Features that are not Polygon / MultiPolygon are skipped.
List<GeoShape> parseGeoShapes(dynamic data) {
  if (data is! Map || data['features'] is! List) return const [];
  final shapes = <GeoShape>[];
  for (final feature in data['features'] as List) {
    if (feature is! Map) continue;
    final geometry = feature['geometry'];
    if (geometry is! Map) continue;
    final name = _featureName(feature['properties']);
    final rawProps = feature['properties'];
    final props = rawProps is Map
        ? Map<String, dynamic>.from(rawProps)
        : <String, dynamic>{};
    final coords = geometry['coordinates'];

    if (geometry['type'] == 'Polygon') {
      final shape = _polygon(coords, name, props);
      if (shape != null) shapes.add(shape);
    } else if (geometry['type'] == 'MultiPolygon' && coords is List) {
      for (final part in coords) {
        final shape = _polygon(part, name, props);
        if (shape != null) shapes.add(shape);
      }
    }
  }
  return shapes;
}

/// One polygon: the first ring is the outline, the rest are holes.
GeoShape? _polygon(dynamic rings, String name, Map<String, dynamic> props) {
  if (rings is! List || rings.isEmpty) return null;
  final outline = _ring(rings.first);
  if (outline.length < 3) return null;
  return GeoShape(
    outline: outline,
    holes: [
      for (final r in rings.skip(1))
        if (_ring(r).length >= 3) _ring(r),
    ],
    name: name,
    props: props,
  );
}

/// A ring of [lng, lat] pairs -> LatLng points.
List<LatLng> _ring(dynamic ring) {
  if (ring is! List) return const [];
  final points = <LatLng>[];
  for (final c in ring) {
    if (c is List && c.length >= 2 && c[0] is num && c[1] is num) {
      points.add(LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()));
    }
  }
  return points;
}

/// A readable name for the feature, if it has one.
String _featureName(dynamic props) {
  if (props is! Map) return '';
  for (final key in const [
    'name',
    'Name',
    'NAME',
    'Catchment',
    'catchment_id',
    'id',
  ]) {
    final v = props[key];
    if (v != null && '$v'.isNotEmpty) return '$v';
  }
  return '';
}
