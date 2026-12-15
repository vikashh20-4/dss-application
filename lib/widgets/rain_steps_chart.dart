import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/time_format.dart';
import '../models/area_rainfall.dart';

/// Bars of the rain in each 3-hour step (mm), for the rainfall card.
/// Shows the first [hours] hours. Under each bar a few times are written.
class RainStepsChart extends StatelessWidget {
  final AreaRainfall rainfall;
  final int hours;

  const RainStepsChart({super.key, required this.rainfall, this.hours = 48});

  @override
  Widget build(BuildContext context) {
    final count = (hours / rainfall.stepHours).round();
    final steps = rainfall.steps.take(count).toList();
    final highest = steps.fold<double>(
      0,
      (m, s) => s.rainMm > m ? s.rainMm : m,
    );
    // A dry forecast still gets a small scale, so the axis reads 0..1.
    final top = highest < 1 ? 1.0 : highest * 1.2;

    return SizedBox(
      height: 120,
      child: BarChart(
        BarChartData(
          maxY: top,
          minY: 0,
          alignment: BarChartAlignment.spaceBetween,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: top / 2,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.brandLine, strokeWidth: 1),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.primary,
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                '${shortDateTime(steps[group.x].time.toLocal())}\n'
                '${rod.toY.toStringAsFixed(1)} mm',
                AppTextStyles.label.copyWith(color: AppColors.onPrimary),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: top / 2,
                getTitlesWidget: (value, _) => Text(
                  value.toStringAsFixed(top < 10 ? 1 : 0),
                  style: _axisStyle,
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 18,
                getTitlesWidget: (value, _) => _timeLabel(steps, value.toInt()),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < steps.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: steps[i].rainMm,
                    width: 5,
                    color: AppColors.brandBlue,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(2),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static final TextStyle _axisStyle = AppTextStyles.label.copyWith(
    fontSize: 9.5,
    color: AppColors.textMuted,
  );

  /// The clock time under every 4th bar (every 12 hours).
  Widget _timeLabel(List<RainStep> steps, int index) {
    if (index < 0 || index >= steps.length || index % 4 != 0) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(clockTime(steps[index].time.toLocal()), style: _axisStyle),
    );
  }
}
