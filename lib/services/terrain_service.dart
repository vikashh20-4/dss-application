import 'package:latlong2/latlong.dart';

import '../config/active_config.dart';
import '../core/network/get_request.dart';
import '../models/terrain_profile.dart';

/// Reads the ground height along a line, via `GET /terrain/profile`.
///
/// The backend wants the line as `lng,lat;lng,lat;...` and answers with the
/// distance and elevation of a sample every ~30 m. Returns null when the call
/// fails or the answer has no heights.
Future<TerrainProfile?> fetchTerrainProfile(List<LatLng> line) async {
  if (line.length < 2) return null;
  final lineText = line
      .map(
        (p) =>
            '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}',
      )
      .join(';');
  final result = await getRequest(
    activeConfig.api.path('terrainProfile'),
    query: {'line': lineText},
  );
  if (!result.ok) return null;
  return TerrainProfile.fromJson(result.data);
}
