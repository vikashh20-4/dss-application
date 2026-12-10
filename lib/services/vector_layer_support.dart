import 'package:flutter/widgets.dart';
import '../config/app_config.dart';
// Web gets the stub (no dart:io packages compiled); mobile gets the real impl.
import 'vector_layer_support_stub.dart'
    if (dart.library.io) 'vector_layer_support_io.dart' as impl;

/// Vector PMTiles layers (river / basin / boundaries) render on mobile only.
/// The web build can't use the PMTiles packages (they need dart:io), so this
/// boundary swaps in a stub there and the real renderer on Android / iOS.

/// True when the platform can render vector PMTiles layers (mobile).
bool get vectorLayersSupported => impl.vectorLayersSupported;

/// Builds a flutter_map layer widget for a vector PMTiles [layer], or null if
/// it can't be built (web, or missing metadata). [fullUrl] is the tile archive
/// URL; [headers] carries the auth token.
Future<Widget?> buildVectorTileLayer(
  MapLayerConfig layer,
  String fullUrl,
  Map<String, String> headers,
) {
  return impl.buildVectorTileLayer(layer, fullUrl, headers);
}
