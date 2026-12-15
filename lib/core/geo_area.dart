import 'package:latlong2/latlong.dart';

import '../models/geo_shape.dart';

/// True if [spot] lies inside [shape] (inside its outline, not in a hole).
bool shapeContains(GeoShape shape, LatLng spot) {
  if (!_ringContains(shape.outline, spot)) return false;
  for (final hole in shape.holes) {
    if (_ringContains(hole, spot)) return false;
  }
  return true;
}

/// The classic "count the edge crossings" test: a ray from the spot going
/// east crosses the ring's edges an odd number of times when it is inside.
bool _ringContains(List<LatLng> ring, LatLng spot) {
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final a = ring[i];
    final b = ring[j];
    final crosses =
        (a.latitude > spot.latitude) != (b.latitude > spot.latitude) &&
        spot.longitude <
            (b.longitude - a.longitude) *
                    (spot.latitude - a.latitude) /
                    (b.latitude - a.latitude) +
                a.longitude;
    if (crosses) inside = !inside;
  }
  return inside;
}
