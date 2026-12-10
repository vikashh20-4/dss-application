import 'package:flutter/widgets.dart';
import '../config/app_config.dart';

/// Web stub: vector PMTiles layers are not available (the packages need
/// dart:io). The map simply shows the point layers there.
bool get vectorLayersSupported => false;

Future<Widget?> buildVectorTileLayer(
  MapLayerConfig layer,
  String fullUrl,
  Map<String, String> headers,
) async =>
    null;
