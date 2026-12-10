import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/time_format.dart';

/// One line on the chart: a label, a color, and its time/value points.
class ChartSeries {
  final String label;
  final Color color;
  final List<ChartPoint> points;
  final bool filled; // draw a soft area under the line
  final String unit; // shown in the touch tooltip, e.g. "m"

  const ChartSeries({
    required this.label,
    required this.color,
    required this.points,
    this.filled = false,
    this.unit = '',
  });
}

/// One (time, value) data point.
class ChartPoint {
  final DateTime time;
  final double value;
  const ChartPoint(this.time, this.value);
}

/// A horizontal reference line (e.g. Danger / Warning / HFL level).
class ChartThreshold {
  final double value;
  final Color color;
  final String label;
  const ChartThreshold(this.value, this.color, this.label);
}

/// A small, reusable multi-series time chart built on fl_chart.
///
/// The lines draw in from the left each time the data changes, touching the
/// chart shows a tooltip with the time and each value, and the bottom labels
/// show clock times for short periods and dates for long ones.
class TimeSeriesChart extends StatelessWidget {
  final List<ChartSeries> series;
  final String yUnit;
  final List<ChartThreshold> thresholds;
  final double height;

  /// Start the vertical axis at zero (for rainfall, gate openings and flow,
  /// which can never be negative).
  final bool zeroBased;

  const TimeSeriesChart({
    super.key,
    required this.series,
    this.yUnit = '',
    this.thresholds = const [],
    this.height = 240,
    this.zeroBased = false,
  });

  @override
  Widget build(BuildContext context) {
    final withData = series.where((s) => s.points.isNotEmpty).toList();
    if (withData.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text('No data to chart',
              style: AppTextStyles.label
                  .copyWith(color: AppColors.textSecondary)),
        ),
      );
    }

    // Common x (time) and y ranges across every series.
    double minX = double.infinity, maxX = -double.infinity;
    double minY = double.infinity, maxY = -double.infinity;
    for (final s in withData) {
      for (final p in s.points) {
        final x = p.time.millisecondsSinceEpoch.toDouble();
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (p.value < minY) minY = p.value;
        if (p.value > maxY) maxY = p.value;
      }
    }
    for (final t in thresholds) {
      if (t.value < minY) minY = t.value;
      if (t.value > maxY) maxY = t.value;
    }
    if (minX == maxX) maxX = minX + 1;
    final pad = (maxY - minY).abs() * 0.12;
    var lowY = minY - pad;
    var highY = maxY + pad;
    if (zeroBased) {
      // From zero up; an all-zero line still gets a sensible 0..1 axis.
      lowY = 0;
      highY = maxY * 1.15;
      if (highY < 1) highY = 1;
    } else if (highY - lowY < 0.001) {
      lowY -= 0.5;
      highY += 0.5;
    }
    final spanY = highY - lowY;
    final shortSpan = (maxX - minX) <= const Duration(hours: 36).inMilliseconds;

    final chart = LineChart(
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: lowY,
        maxY: highY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: AppColors.brandLine.withValues(alpha: 0.7),
            strokeWidth: 0.8,
            dashArray: const [4, 4],
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 46,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    _axisNumber(value, spanY),
                    textAlign: TextAlign.right,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 10,
                      color: AppColors.brandInkSoft,
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: (maxX - minX) / 3,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  // keep the edge labels inside the card
                  return const SizedBox.shrink();
                }
                final dt = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    shortSpan ? clockTime(dt) : shortDate(dt),
                    style: AppTextStyles.label.copyWith(
                      fontSize: 10,
                      color: AppColors.brandInkSoft,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            for (final t in thresholds)
              HorizontalLine(
                y: t.value,
                color: t.color,
                strokeWidth: 1.2,
                dashArray: const [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style:
                      AppTextStyles.label.copyWith(fontSize: 9, color: t.color),
                  labelResolver: (_) => t.label,
                ),
              ),
          ],
        ),
        lineTouchData: LineTouchData(
          handleBuiltInTouches: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.brandNavy,
            tooltipBorderRadius: BorderRadius.circular(12),
            tooltipPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            maxContentWidth: 240, // wide enough that "Rainfall 0 mm" stays on one line
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (spots) => [
              for (var i = 0; i < spots.length; i++)
                _tooltipItem(withData[spots[i].barIndex], spots[i], i == 0),
            ],
          ),
        ),
        lineBarsData: [
          for (final s in withData)
            LineChartBarData(
              spots: [
                for (final p in s.points)
                  FlSpot(p.time.millisecondsSinceEpoch.toDouble(), p.value),
              ],
              color: s.color,
              barWidth: 2.4,
              isCurved: true,
              curveSmoothness: 0.18,
              preventCurveOverShooting: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: s.filled,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    s.color.withValues(alpha: 0.26),
                    s.color.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    // Draw the lines in from the left whenever the data changes.
    return TweenAnimationBuilder<double>(
      key: ValueKey(_signature(withData)),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => ClipRect(
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: v,
          child: child,
        ),
      ),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: chart,
      ),
    );
  }

  /// A tooltip row: the first row also shows the time.
  LineTooltipItem _tooltipItem(ChartSeries s, LineBarSpot spot, bool first) {
    final time = DateTime.fromMillisecondsSinceEpoch(spot.x.toInt());
    final unit = s.unit.isEmpty ? '' : ' ${s.unit}';
    return LineTooltipItem(
      first ? '${shortDateTime(time)}\n' : '',
      AppTextStyles.label.copyWith(
        color: Colors.white.withValues(alpha: 0.7),
        fontSize: 11,
        height: 1.5,
      ),
      children: [
        TextSpan(
          text: '${s.label}  ',
          style: AppTextStyles.label.copyWith(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        TextSpan(
          text: '${_valueText(spot.y)}$unit',
          style: AppTextStyles.label.copyWith(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  /// Changes whenever the lines change, so the reveal animation replays.
  String _signature(List<ChartSeries> list) {
    return [
      for (final s in list)
        '${s.label}:${s.points.length}:${s.points.first.time.millisecondsSinceEpoch}:${s.points.last.time.millisecondsSinceEpoch}',
    ].join('|');
  }

  static String _valueText(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(2);
  }

  /// Axis labels: whole numbers for wide ranges, decimals for narrow ones.
  static String _axisNumber(double v, double span) {
    if (span >= 20) return v.toStringAsFixed(0);
    if (span >= 2) return v.toStringAsFixed(1);
    return v.toStringAsFixed(2);
  }
}
