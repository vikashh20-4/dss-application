import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../config/app_config.dart';
import '../models/geo_shape.dart';

/// Draws GeoJSON area shapes (catchments, soil zones, ...) on the map:
/// a light fill with a solid outline. The fill is the layer's colour, or each
/// area's own colour when the layer has a palette (see [MapLayerConfig.palette]).
class GeoPolygonLayer extends StatelessWidget {
  final MapLayerConfig layer;
  final List<GeoShape> shapes;

  const GeoPolygonLayer({super.key, required this.layer, required this.shapes});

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
            color: layer
                .areaColor(s.props)
                .withValues(alpha: layer.fillOpacity * layer.opacity),
            // Class layers (hazard, land use, ...) draw each outline in its
            // own class colour; other layers use the layer colour.
            borderColor:
                (layer.classes.isEmpty ? layer.color : layer.areaColor(s.props))
                    .withValues(alpha: layer.opacity),
            borderStrokeWidth: layer.strokeWidth,
          ),
      ],
    );
  }
}
