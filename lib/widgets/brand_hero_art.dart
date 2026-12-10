import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Animated terrain artwork used behind the navy hero on the login and home screens.
///
/// Soft topographic contour lines drift slowly, one of them is lit up as a
/// "river", and a small light travels along it. It is drawn with Flutter's
/// canvas — no image files and no extra packages.
class BrandHeroArt extends StatefulWidget {
  /// Where the lit "river" line should sit, as a fraction of the height
  /// (0 = top, 1 = bottom). Screens use this to keep it clear of their text.
  /// When null, a default spot is used.
  final double? riverFraction;

  const BrandHeroArt({super.key, this.riverFraction});

  @override
  State<BrandHeroArt> createState() => _BrandHeroArtState();
}

class _BrandHeroArtState extends State<BrandHeroArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: only the artwork repaints each frame, not the screen.
    return RepaintBoundary(
      child: CustomPaint(
        painter: _ContourPainter(_controller, widget.riverFraction),
        size: Size.infinite,
      ),
    );
  }
}

class _ContourPainter extends CustomPainter {
  final Animation<double> animation;
  final double? riverFraction;

  _ContourPainter(this.animation, this.riverFraction)
      : super(repaint: animation);

  static const int _lineCount = 24;
  static const int _defaultRiverIndex = 5;

  /// Which contour line is lit up as the "river". Chosen so it sits in an empty
  /// band of the hero and never runs behind the text. (Lines start at 6% of the
  /// height and are spaced 4.5% apart.)
  int get _riverIndex {
    final f = riverFraction;
    if (f == null) return _defaultRiverIndex;
    return ((f - 0.06) / 0.045).round().clamp(0, _lineCount - 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 0..2π, loops seamlessly so the motion never "jumps".
    final t = animation.value * 2 * math.pi;

    _paintGlow(canvas, size);

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    Path? river;

    for (var i = 0; i < _lineCount; i++) {
      final path = _contour(size, i, t);
      if (i == _riverIndex) {
        river = path;
        continue;
      }
      // Every fourth line is a little stronger, like map index contours.
      final strong = i % 4 == 0;
      linePaint.color =
          AppColors.brandSky.withValues(alpha: strong ? 0.17 : 0.08);
      canvas.drawPath(path, linePaint);
    }

    if (river != null) _paintRiver(canvas, river);
  }

  /// One flowing contour line across the whole width.
  Path _contour(Size size, int i, double t) {
    final baseY = size.height * (0.06 + i * 0.045);
    final amplitude = 8 + i * 1.5;
    final path = Path();
    var first = true;
    for (double x = -12; x <= size.width + 12; x += 8) {
      final y = baseY +
          math.sin(x * 0.012 + i * 0.5 + t) * amplitude +
          math.sin(x * 0.03 - i * 0.35 + 2 * t) * 4;
      if (first) {
        path.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  /// A soft blue light in the top-left corner for depth.
  void _paintGlow(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shader = RadialGradient(
      center: const Alignment(-0.95, -0.95),
      radius: 1.15,
      colors: [
        AppColors.brandBlue.withValues(alpha: 0.42),
        AppColors.brandBlue.withValues(alpha: 0),
      ],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  /// The lit "river" line with a glow, and a light travelling along it.
  void _paintRiver(Canvas canvas, Path river) {
    canvas.drawPath(
      river,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = AppColors.brandBlue.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(
      river,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..color = AppColors.brandSky.withValues(alpha: 0.95),
    );

    final metrics = river.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final tangent =
        metric.getTangentForOffset(metric.length * animation.value);
    if (tangent == null) return;

    canvas.drawCircle(
      tangent.position,
      10,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawCircle(tangent.position, 3, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _ContourPainter oldDelegate) =>
      oldDelegate.riverFraction != riverFraction;
}
