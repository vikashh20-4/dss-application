import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../config/app_config.dart';
import '../core/network/api_env.dart';
import '../core/network/api_headers.dart';

/// Draws a raster image-tile layer from our backend (elevation, slope, land
/// cover, contours, ...). [MapLayerConfig.path] is an XYZ template such as
/// '/tiff/NDSS_Slope_30m_RGB_cog/{z}/{x}/{y}.png'. The login token is sent
/// with each tile, because most of these tiles need it.
class RasterOverlayLayer extends StatelessWidget {
  final MapLayerConfig layer;

  const RasterOverlayLayer({super.key, required this.layer});

  @override
  Widget build(BuildContext context) {
    final token = ApiHeaders.token;
    return Opacity(
      opacity: layer.opacity,
      child: TileLayer(
        urlTemplate: ApiEnv.url(layer.path),
        tileProvider: NetworkTileProvider(headers: {
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        }),
        userAgentPackageName: 'com.fams.dss_app',
      ),
    );
  }
}
