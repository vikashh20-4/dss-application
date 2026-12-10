import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import 'count_up_number.dart';
import 'sparkline.dart';

/// One live number on the station page: a coloured icon, the label, the latest
/// value (it rolls up when it appears), a short note, and a small trend line.
class StationMetricTile extends StatelessWidget {
  static const double height = 172;

  final String label;
  final IconData icon;
  final Color color;
  final double value;
  final int decimals;
  final String unit;
  final double rollFrom; // where the number starts rolling from
  final String? note;
  final IconData? noteIcon;
  final Color? noteColor;
  final List<double> spark;

  const StationMetricTile({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.value,
    required this.decimals,
    required this.unit,
    this.rollFrom = 0,
    this.note,
    this.noteIcon,
    this.noteColor,
    this.spark = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.brandLine),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.09),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.brandInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: CountUpNumber(
                    value: value,
                    decimals: decimals,
                    from: rollFrom,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 30,
                      height: 1.1,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.9,
                      color: AppColors.brandNavy,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                unit,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.brandInkSoft,
                  fontSize: 13,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (note != null)
            Row(
              children: [
                if (noteIcon != null) ...[
                  Icon(noteIcon, size: 14, color: noteColor),
                  const SizedBox(width: 3),
                ],
                Expanded(
                  child: Text(
                    note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      color: noteColor ?? AppColors.brandInk,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
          const Spacer(),
          Sparkline(values: spark, color: color, height: 38),
        ],
      ),
    );
  }
}
