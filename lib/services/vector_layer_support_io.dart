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
    final theme = ThemeReader().read(_styleJson(layer, sourceLayers));

    return VectorTileLayer(
      tileProviders: TileProviders({_sourceName(layer): provider}),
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

/// Builds a minimal Mapbox-GL style: for each source-layer, a lightly shaded
/// inside for areas (basins, reservoirs; skipped when
/// [MapLayerConfig.fillArea] is false) and a line for outlines and rivers.
///
/// Every layer gets its OWN style id and source name. The tile library caches
/// drawn tiles by style id and downloaded tile data by source name (both also
/// on disk), so a shared name would make one layer show another layer's
/// tiles. The version changes when the look changes, so old cached drawings
/// are not reused after a colour/width change.
Map<String, dynamic> _styleJson(
  MapLayerConfig layer,
  List<String> sourceLayers,
) {
  final color = layer.color;
  final strokeWidth = layer.strokeWidth;
  final fillArea = layer.fillArea;
  final source = _sourceName(layer);
  final hex = _hex(color);
  final layers = <Map<String, dynamic>>[];
  for (final sl in sourceLayers) {
    if (fillArea) {
      layers.add({
        'id': '$sl-fill',
        'type': 'fill',
        'source': source,
        'source-layer': sl,
        // Shade only real areas. Without this, river LINES get closed into
        // big shaded wedges.
        'filter': ['==', r'$type', 'Polygon'],
        'paint': {'fill-color': hex, 'fill-opacity': layer.vectorFillOpacity},
      });
    }
    layers.add({
      'id': '$sl-line',
      'type': 'line',
      'source': source,
      'source-layer': sl,
      'paint': {'line-color': hex, 'line-width': strokeWidth},
    });
  }
  return {
    'version': 8,
    'id': 'dss-${layer.id}',
    'metadata': {
      'version':
          'r${_styleRevision}_${color.toARGB32().toRadixString(16)}_${strokeWidth}_${fillArea}_${layer.vectorFillOpacity}',
    },
    'sources': {
      source: {'type': 'vector'},
    },
    'layers': layers,
  };
}

/// Bump this when the way layers are drawn changes, so tiles already drawn
/// and saved on the phone are not reused.
const int _styleRevision = 3;

/// The tile source name for a layer, unique per layer (see [_styleJson]).
String _sourceName(MapLayerConfig layer) => 'dss_${layer.id}';

/// '#RRGGBB' from a Color.
String _hex(Color color) {
  final argb = color.toARGB32();
  return '#${(argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0')}';
}
