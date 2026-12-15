import '../config/active_config.dart';
import '../core/network/get_request.dart';
import '../models/flood_library.dart';

/// Small child functions over the shared network layer for the flood maps.

/// True when this app's backend has the flood library (Nasik does).
bool get hasFloodLibrary =>
    activeConfig.api.endpoints.containsKey('floodLibrary');

/// Loads the list of library discharges and the gauge levels for each.
/// GET /flood/library. Returns null when it could not be read.
Future<FloodLibrary?> fetchFloodLibrary() async {
  final result = await getRequest(activeConfig.api.path('floodLibrary'));
  if (!result.ok) return null;
  return FloodLibrary.fromJson(result.data);
}

/// The map tile address of one library picture. [waterLevel] picks the
/// water surface level picture instead of the depth picture.
/// e.g. '/flood/tile/depth/850/{z}/{x}/{y}.png'
String floodTilePath(FloodFlow flow, {required bool waterLevel}) {
  return activeConfig.api
      .path('floodTile')
      .replaceAll('{mode}', waterLevel ? 'wse' : 'depth')
      .replaceAll('{q}', flow.dischargeText);
}
