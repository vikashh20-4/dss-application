import 'package:flutter/widgets.dart';
import 'package:pmtiles/pmtiles.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_map_tiles_pmtiles/vector_map_tiles_pmtiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart';
import '../config/app_config.dart';

/// Mobile (Android / iOS) implementation of vector PMTiles rendering.
///
/// It opens the archive with the auth token, reads the source-layer names from
/// the archive metadata, and builds a simple one-color theme so the layer draws
/// in the color set in config.
bool get vectorLayersSupported => true;

Future<Widget?> buildVectorTileLayer(
  MapLayerConfig layer,
  String fullUrl,
  Map<String, String> headers,
) async {
  try {
    final archive = await PmTilesArchive.fromUri(
      Uri.parse(fullUrl),
      headers: headers,
    );
    final sourceLayers = await _readSourceLayers(archive);
    if (sourceLayers.isEmpty) return null; // nothing we can style

    final provider = PmTilesVectorTileProvider.fromArchive(archive);
    final theme = ThemeReader().read(
      _styleJson(sourceLayers, layer.color, layer.strokeWidth),
    );

    return VectorTileLayer(
      tileProviders: TileProviders({'src': provider}),
      theme: theme,
      // Let the layer overzoom past the archive's native max zoom, so rivers /
      // basins / boundaries stay drawn when the user zooms in instead of
      // disappearing. 18 matches the map's maxZoom.
      maximumZoom: 18,
    );
  } catch (_) {
    // Tile service down, not authed, or a bad archive: just skip the layer.
    return null;
  }
}

/// Reads the vector-tile source-layer ids from the archive's JSON metadata.
Future<List<String>> _readSourceLayers(PmTilesArchive archive) async {
  final meta = await archive.metadata;
  final names = <String>[];
  if (meta is Map && meta['vector_layers'] is List) {
    for (final vl in meta['vector_layers'] as List) {
      if (vl is Map && vl['id'] != null) names.add(vl['id'].toString());
    }
  }
  return names;
}

/// Builds a minimal Mapbox-GL style: for each source-layer, a filled area
/// (for polygons like basins/boundaries) and an outline/line (for rivers).
Map<String, dynamic> _styleJson(
  List<String> sourceLayers,
  Color color,
  double strokeWidth,
) {
  final hex = _hex(color);
  final layers = <Map<String, dynamic>>[];
  for (final sl in sourceLayers) {
    layers.add({
      'id': '$sl-fill',
      'type': 'fill',
      'source': 'src',
      'source-layer': sl,
      'paint': {'fill-color': hex, 'fill-opacity': 0.12},
    });
    layers.add({
      'id': '$sl-line',
      'type': 'line',
      'source': 'src',
      'source-layer': sl,
      'paint': {'line-color': hex, 'line-width': strokeWidth},
    });
  }
  return {
    'version': 8,
    'sources': {
      'src': {'type': 'vector'},
    },
    'layers': layers,
  };
}

/// '#RRGGBB' from a Color.
String _hex(Color color) {
  final argb = color.toARGB32();
  return '#${(argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0')}';
}
