import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../core/geo_distance.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/terrain_profile.dart';

/// An area chart of the ground along a line: distance along the bottom,
/// height above sea level up the side. Touch it to read a point.
class GroundProfileChart extends StatelessWidget {
  final TerrainProfile profile;
  final MapToolsTexts texts;
  final double height;

  const GroundProfileChart({
    super.key,
    required this.profile,
    required this.texts,
    this.height = 150,
  });

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[
      for (var i = 0; i < profile.distances.length; i++)
        if (profile.elevations[i] != null)
          FlSpot(profile.distances[i], profile.elevations[i]!),
    ];
    final heights = profile.knownElevations;
    final low = heights.reduce((a, b) => a < b ? a : b);
    final high = heights.reduce((a, b) => a > b ? a : b);
    // A little room above and below so the line never touches the edges.
    final pad = ((high - low) * 0.12).clamp(5.0, double.infinity);

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: profile.length,
          minY: low - pad,
          maxY: high + pad,
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.border, strokeWidth: 0.6),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) => _isEdge(value, meta)
                    ? const SizedBox.shrink()
                    : _axisLabel('${value.round()} ${texts.elevationUnit}'),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: _niceStep(profile.length),
                getTitlesWidget: (value, meta) =>
                    _isEdge(value, meta) && value != meta.min
                    ? const SizedBox.shrink()
                    : _axisLabel(formatDistance(value, texts)),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.primary,
              getTooltipItems: (touched) => [
                for (final t in touched)
                  LineTooltipItem(
                    '${t.y.round()} ${texts.elevationUnit}\n'
                    '${formatDistance(t.x, texts)}',
                    AppTextStyles.label.copyWith(color: Colors.white),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              color: AppColors.stationDam,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.stationDam.withValues(alpha: 0.35),
                    AppColors.stationDam.withValues(alpha: 0.04),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// True for the label fl_chart adds at the very ends of an axis. Those
  /// fall on odd values (e.g. "758 m"), so they are left out.
  bool _isEdge(double value, TitleMeta meta) {
    final step = meta.appliedInterval;
    final onStep = (value / step - (value / step).round()).abs() < 0.001;
    return !onStep && (value == meta.min || value == meta.max);
  }

  Widget _axisLabel(String text) {
    return Text(
      text,
      style: AppTextStyles.label.copyWith(fontSize: 9, letterSpacing: 0),
    );
  }

  /// A round step for the distance labels, about 4 labels across.
  double _niceStep(double length) {
    if (length <= 0) return 1;
    const steps = <double>[100, 250, 500, 1000, 2000, 2500, 5000, 10000, 20000];
    for (final s in steps) {
      if (length / s <= 4) return s;
    }
    return 50000;
  }
}
