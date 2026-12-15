import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';

/// A north arrow for the map. It turns with the map so it always points to
/// north; tapping it turns the map back so north is up again.
///
/// It listens to the map by itself, so the rest of the screen does not have to
/// rebuild every time the map moves.
class MapCompass extends StatelessWidget {
  final MapController controller;
  final String tooltip;

  const MapCompass({
    super.key,
    required this.controller,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MapEvent>(
      stream: controller.mapEventStream,
      builder: (context, _) {
        final degrees = _rotation();
        return Tooltip(
          message: tooltip,
          child: Material(
            color: AppColors.surface,
            elevation: 2,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              onTap: () => controller.rotate(0),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border),
                ),
                child: Transform.rotate(
                  angle: degrees * math.pi / 180,
                  child: const CustomPaint(painter: _NeedlePainter()),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The map's current turn, in degrees (0 before the map is ready).
  double _rotation() {
    try {
      return controller.camera.rotation;
    } catch (_) {
      return 0; // the map has not been drawn yet
    }
  }
}

/// A two-colour compass needle: red half points north, grey half south.
class _NeedlePainter extends CustomPainter {
  const _NeedlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const halfLength = 14.0;
    const halfWidth = 5.0;
    final north = Path()
      ..moveTo(c.dx, c.dy - halfLength)
      ..lineTo(c.dx + halfWidth, c.dy)
      ..lineTo(c.dx - halfWidth, c.dy)
      ..close();
    final south = Path()
      ..moveTo(c.dx, c.dy + halfLength)
      ..lineTo(c.dx + halfWidth, c.dy)
      ..lineTo(c.dx - halfWidth, c.dy)
      ..close();
    canvas.drawPath(north, Paint()..color = AppColors.danger);
    canvas.drawPath(south, Paint()..color = AppColors.borderStrong);
    canvas.drawCircle(c, 2, Paint()..color = AppColors.surface);
  }

  @override
  bool shouldRepaint(_NeedlePainter old) => false;
}
