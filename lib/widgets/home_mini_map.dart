import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config/active_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/geo_point.dart';

/// A small, real map preview for the Home screen. It shows the forecasting
/// points (and RTDAS stations) on a real base map, but does not pan or zoom —
/// tapping anywhere opens the full Map tab.
class HomeMiniMap extends StatelessWidget {
  final List<GeoPoint> forecastPoints;
  final List<GeoPoint> rtdasPoints;
  final VoidCallback onOpen;

  const HomeMiniMap({
    super.key,
    required this.forecastPoints,
    required this.rtdasPoints,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final config = activeConfig;
    // Cap RTDAS markers so the preview stays light.
    final rtdas = rtdasPoints.take(250).toList();

    // Fit to the points we have, else fall back to the configured center.
    final all = [
      for (final p in forecastPoints)
        if (p.lat != 0 || p.lng != 0) LatLng(p.lat, p.lng),
      for (final p in rtdas)
        if (p.lat != 0 || p.lng != 0) LatLng(p.lat, p.lng),
    ];

    final radius = BorderRadius.circular(22);
    return Container(
      height: 224,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.1),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // The real map, not interactive (the whole card is one button).
            Positioned.fill(
              child: IgnorePointer(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter:
                        LatLng(config.mapCenterLat, config.mapCenterLng),
                    initialZoom: config.mapInitialZoom - 1,
                    initialCameraFit: all.length >= 2
                        ? CameraFit.bounds(
                            bounds: LatLngBounds.fromPoints(all),
                            padding: const EdgeInsets.all(28),
                          )
                        : null,
                    interactionOptions:
                        const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    TileLayer(
                      // Satellite shows the station dots best.
                      urlTemplate: config.basemaps
                          .firstWhere((b) => b.name == 'Satellite',
                              orElse: () => config.basemaps.first)
                          .urlTemplate,
                      userAgentPackageName: 'com.fams.dss_app',
                    ),
                    MarkerLayer(
                      markers: [
                        for (final p in rtdas)
                          Marker(
                            point: LatLng(p.lat, p.lng),
                            width: 10,
                            height: 10,
                            child: _dot(AppColors.markerNormal),
                          ),
                        for (final p in forecastPoints)
                          Marker(
                            point: LatLng(p.lat, p.lng),
                            width: 13,
                            height: 13,
                            child: _dot(AppColors.warning),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // A soft navy fade at the bottom so the legend chip reads well.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 70,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.brandNavy.withValues(alpha: 0),
                        AppColors.brandNavy.withValues(alpha: 0.45),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Legend (bottom-left): what the dots mean.
            Positioned(
              left: 12,
              bottom: 12,
              child: _chip(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _dot(AppColors.markerNormal, size: 9),
                    const SizedBox(width: 6),
                    Text('RTDAS', style: _chipText),
                    if (forecastPoints.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      _dot(AppColors.warning, size: 9),
                      const SizedBox(width: 6),
                      Text('Forecast', style: _chipText),
                    ],
                  ],
                ),
              ),
            ),
            // "Expand" button (top-right).
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brandNavy.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(Icons.open_in_full_rounded,
                    size: 16, color: AppColors.brandNavy),
              ),
            ),
            // Tap anywhere to open the full map, with a proper ripple.
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: onOpen),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle get _chipText => AppTextStyles.label.copyWith(
        color: AppColors.brandNavy,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      );

  Widget _dot(Color color, {double size = 10}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.3),
      ),
    );
  }

  Widget _chip({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
      ),
      child: child,
    );
  }
}
