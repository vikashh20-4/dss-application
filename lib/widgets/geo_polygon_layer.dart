import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../config/app_config.dart';
import '../models/geo_shape.dart';

/// Draws GeoJSON area shapes (catchments, soil zones, ...) on the map:
/// a light fill in the layer's color with a solid outline.
class GeoPolygonLayer extends StatelessWidget {
  final MapLayerConfig layer;
  final List<GeoShape> shapes;

  const GeoPolygonLayer({
    super.key,
    required this.layer,
    required this.shapes,
  });

  @override
  Widget build(BuildContext context) {
    return PolygonLayer(
      // Big files (soil, catchments) have many points; simplifying keeps the
      // map smooth when zoomed out.
      simplificationTolerance: 0.4,
      polygons: [
        for (final s in shapes)
          Polygon(
            points: s.outline,
            holePointsList: s.holes.isEmpty ? null : s.holes,
            color: layer.color.withValues(alpha: 0.16 * layer.opacity),
            borderColor: layer.color.withValues(alpha: layer.opacity),
            borderStrokeWidth: layer.strokeWidth,
          ),
      ],
    );
  }
}
