import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/rtdas_series.dart';

/// The gate openings of a dam, one upright meter per gate. The fill grows up
/// to the gate's current opening (measured against the widest opening ever
/// seen), and closed gates stay empty.
class GateMeters extends StatelessWidget {
  final List<RtdasSeries> gates; // the gates to draw
  final int openCount;
  final int totalGates;
  final String summary; // e.g. "3 of 8 gates open"

  const GateMeters({
    super.key,
    required this.gates,
    required this.openCount,
    required this.totalGates,
    required this.summary,
  });

  static const double _meterHeight = 104;

  @override
  Widget build(BuildContext context) {
    // The widest opening any gate has ever had: the top of every meter.
    var widest = 0.0;
    for (final g in gates) {
      if (g.max > widest) widest = g.max;
    }
    if (widest <= 0) widest = 1;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.brandLine),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _summaryPill(),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final g in gates)
                Expanded(child: _meter(g, widest)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryPill() {
    final anyOpen = openCount > 0;
    final color = anyOpen ? AppColors.brandBlue : AppColors.brandInkSoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 7,
            width: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(
            summary,
            style: AppTextStyles.label.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _meter(RtdasSeries gate, double widest) {
    final value = gate.latest.value;
    final open = value > 0;
    final fraction = (value / widest).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            open ? value.toStringAsFixed(2) : '0',
            style: AppTextStyles.label.copyWith(
              color: open ? AppColors.brandNavy : AppColors.brandInkSoft,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 6),
          // The meter: an empty track with a fill that grows up from the base.
          SizedBox(
            height: _meterHeight,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.brandCanvas,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: fraction),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => FractionallySizedBox(
                    heightFactor: v,
                    widthFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [AppColors.brandSky, AppColors.brandBlue],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Text(
            gate.param.label.replaceFirst('Gate ', 'G'),
            style: AppTextStyles.label.copyWith(
              color: AppColors.brandInk,
              fontWeight: FontWeight.w600,
              fontSize: 11,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
