import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// The two kinds of forecast location the map shows.
enum StationKind { dam, gauge }

/// Decides if a forecast location is a dam or a river gauge from its name.
///
/// The web portal uses the same rule: a name with the word "dam" in it is a
/// dam, everything else is a river gauge.
StationKind stationKindOf(String name) {
  return name.toLowerCase().contains('dam')
      ? StationKind.dam
      : StationKind.gauge;
}

/// A round navy dam badge or a square teal gauge badge, with a white icon.
///
/// Drawn by hand (no image files, no icon package) so it stays sharp at any
/// size and matches the web portal's markers.
class StationBadge extends StatelessWidget {
  final StationKind kind;
  final double size;

  const StationBadge({super.key, required this.kind, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _StationBadgePainter(kind),
    );
  }
}

/// Paints the badge on a 56 x 56 grid, scaled to the real size.
class _StationBadgePainter extends CustomPainter {
  final StationKind kind;

  _StationBadgePainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 56, size.height / 56);
    _paintShadow(canvas);
    _paintBackground(canvas);
    // The icon is drawn on a 24 x 24 grid placed in the middle of the badge.
    canvas.translate(13, 13);
    canvas.scale(1.25);
    final iconPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      kind == StationKind.dam ? _damIcon() : _gaugeIcon(),
      iconPaint,
    );
  }

  /// A soft shadow just below the badge.
  void _paintShadow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(28, 31), width: 46, height: 44),
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );
  }

  /// Navy circle for a dam, teal rounded square for a gauge, white border.
  void _paintBackground(Canvas canvas) {
    final isDam = kind == StationKind.dam;
    final fill = Paint()
      ..color = isDam ? AppColors.stationDam : AppColors.stationGauge;
    final border = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    if (isDam) {
      canvas.drawCircle(const Offset(28, 28), 22, fill);
      canvas.drawCircle(const Offset(28, 28), 22, border);
    } else {
      final box = RRect.fromLTRBR(7, 7, 49, 49, const Radius.circular(11));
      canvas.drawRRect(box, fill);
      canvas.drawRRect(box, border);
    }
  }

  /// Dam icon: a dam wall on the ground with water waves behind it.
  Path _damIcon() {
    return Path()
      ..moveTo(3, 20)
      ..lineTo(21, 20) // ground
      ..moveTo(10, 20)
      ..lineTo(10, 5)
      ..lineTo(12.5, 5)
      ..lineTo(18, 20) // dam wall
      ..addPath(_wave(3, 10), Offset.zero)
      ..addPath(_wave(3, 14.5), Offset.zero);
  }

  /// Gauge icon: a measuring staff with tick marks standing in water.
  Path _gaugeIcon() {
    return Path()
      ..addRect(const Rect.fromLTRB(9.5, 3, 14.5, 21)) // the staff
      ..moveTo(9.5, 6.5)
      ..lineTo(12, 6.5) // tick marks
      ..moveTo(9.5, 10)
      ..lineTo(13, 10)
      ..moveTo(9.5, 13.5)
      ..lineTo(12, 13.5)
      ..addPath(_wave(2.5, 17), Offset.zero)
      ..addPath(_wave(14.5, 17), Offset.zero);
  }

  /// One small water wave, 7 units wide, starting at (x, y).
  Path _wave(double x, double y) {
    return Path()
      ..moveTo(x, y)
      ..cubicTo(x + 1.2, y + 1, x + 2.3, y + 1, x + 3.5, y)
      ..cubicTo(x + 4.7, y - 1, x + 5.8, y - 1, x + 7, y);
  }

  @override
  bool shouldRepaint(_StationBadgePainter old) => old.kind != kind;
}
