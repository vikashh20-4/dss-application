import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config/active_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// A small map that shows where a station is, with a pin that keeps pulsing.
/// It does not pan or zoom; it is a picture of the location.
class StationLocationMap extends StatelessWidget {
  final double lat;
  final double lng;
  final Color color;

  const StationLocationMap({
    super.key,
    required this.lat,
    required this.lng,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final config = activeConfig;
    final point = LatLng(lat, lng);
    final radius = BorderRadius.circular(22);

    return Container(
      height: 200,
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
            Positioned.fill(
              child: IgnorePointer(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: point,
                    initialZoom: 10.5,
                    interactionOptions:
                        const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: config.basemaps.first.urlTemplate,
                      userAgentPackageName: 'com.fams.dss_app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: point,
                          width: 90,
                          height: 90,
                          child: _PulsingPin(color: color),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_rounded,
                        size: 14, color: AppColors.brandBlue),
                    const SizedBox(width: 5),
                    Text(
                      _coords(),
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.brandNavy,
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _coords() {
    final ns = lat >= 0 ? 'N' : 'S';
    final ew = lng >= 0 ? 'E' : 'W';
    return '${lat.abs().toStringAsFixed(4)}°$ns, ${lng.abs().toStringAsFixed(4)}°$ew';
  }
}

/// A map pin: a solid dot with two rings that spread out and fade, over and
/// over.
class _PulsingPin extends StatefulWidget {
  final Color color;

  const _PulsingPin({required this.color});

  @override
  State<_PulsingPin> createState() => _PulsingPinState();
}

class _PulsingPinState extends State<_PulsingPin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Stack(
          alignment: Alignment.center,
          children: [
            _ring((_controller.value) % 1),
            _ring((_controller.value + 0.5) % 1),
            Container(
              height: 18,
              width: 18,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.5),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// One ring at stage [t] (0 = just born, 1 = faded away).
  Widget _ring(double t) {
    final size = 18 + 62 * t;
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.color.withValues(alpha: 0.28 * (1 - t)),
      ),
    );
  }
}
