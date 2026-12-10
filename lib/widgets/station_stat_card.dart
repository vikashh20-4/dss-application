import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/rtdas_series.dart';

/// The numbers for one parameter over the chosen period: lowest, average and
/// highest, plus a bar showing where the latest reading sits between the low
/// and the high. The marker slides to its place when the card appears.
class StationStatCard extends StatelessWidget {
  final RtdasSeries series;
  final RtdasRange range;
  final StationDetailTexts texts;

  const StationStatCard({
    super.key,
    required this.series,
    required this.range,
    required this.texts,
  });

  @override
  Widget build(BuildContext context) {
    final pts = series.within(range);
    final param = series.param;
    final lo = minOf(pts);
    final hi = maxOf(pts);
    final avg = averageOf(pts);
    final latest = series.latest.value;
    final fraction = hi - lo < 1e-9 ? 0.5 : ((latest - lo) / (hi - lo)).clamp(0.0, 1.0);
    final d = param.decimals;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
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
          Row(
            children: [
              Container(
                height: 10,
                width: 10,
                decoration: BoxDecoration(
                    color: param.color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  param.label,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.brandNavy,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (param.unit.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.brandCanvas,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    param.unit,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.brandInk,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                      letterSpacing: 0,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _stat(texts.minLabel, lo.toStringAsFixed(d)),
              _stat(texts.avgLabel, avg.toStringAsFixed(d)),
              _stat(texts.maxLabel, hi.toStringAsFixed(d)),
            ],
          ),
          const SizedBox(height: 18),
          _rangeBar(param.color, fraction),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.label.copyWith(
              color: AppColors.brandInkSoft,
              fontSize: 11.5,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.brandNavy,
              fontWeight: FontWeight.w600,
              fontSize: 17,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  /// A track from the low to the high; the fill and marker slide to where the
  /// latest reading sits.
  Widget _rangeBar(Color color, double fraction) {
    return SizedBox(
      height: 16,
      child: LayoutBuilder(
        builder: (context, c) {
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: fraction),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) {
              final x = (c.maxWidth - 16) * v; // marker is 16 wide
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppColors.brandCanvas,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Container(
                    height: 6,
                    width: x + 8,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [color.withValues(alpha: 0.35), color],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Positioned(
                    left: x,
                    child: Container(
                      height: 16,
                      width: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 3.5),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
