import 'package:latlong2/latlong.dart';

import 'geo_shape.dart';

/// One area whose rainfall forecast the user asked for: a river basin, or
/// the catchment that drains to a point. A basin can have several parts.
class RainArea {
  final String name; // shown on the card, e.g. "Darna Basin"
  final List<GeoShape> parts;

  const RainArea({required this.name, required this.parts});

  /// The size in km² written in the map file (its "Area" field), or null.
  double? get knownAreaKm2 {
    for (final part in parts) {
      final value = double.tryParse('${part.props['Area'] ?? ''}');
      if (value != null && value > 0) return value;
    }
    return null;
  }

  /// The area as one GeoJSON Feature (a MultiPolygon), for the backend.
  Map<String, dynamic> toGeoJson() {
    List<List<double>> ring(List<LatLng> points) => [
      for (final p in points) [p.longitude, p.latitude],
    ];
    return {
      'type': 'Feature',
      'properties': {'name': name},
      'geometry': {
        'type': 'MultiPolygon',
        'coordinates': [
          for (final part in parts)
            [ring(part.outline), for (final hole in part.holes) ring(hole)],
        ],
      },
    };
  }
}
