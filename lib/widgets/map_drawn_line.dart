import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/theme/app_colors.dart';

/// The line the user draws with the Measure / Ground profile tools: a navy
/// line with a white edge (so it shows on any basemap) and a dot on each
/// point. Put it inside `FlutterMap(children: [...])`.
class MapDrawnLine extends StatelessWidget {
  final List<LatLng> points;

  const MapDrawnLine({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (points.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: points,
                strokeWidth: 4,
                color: AppColors.stationDam,
                borderStrokeWidth: 2,
                borderColor: Colors.white,
              ),
            ],
          ),
        CircleLayer(
          circles: [
            for (var i = 0; i < points.length; i++)
              CircleMarker(
                point: points[i],
                radius: i == 0 ? 7 : 5, // the start point is a little bigger
                color: i == 0 ? AppColors.stationDam : Colors.white,
                borderColor: AppColors.stationDam,
                borderStrokeWidth: 2.5,
              ),
          ],
        ),
      ],
    );
  }
}
