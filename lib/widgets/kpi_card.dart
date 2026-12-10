import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import 'count_up_text.dart';

/// One headline number on the Home screen: a tinted icon, a big number that
/// counts up, and a short caption. [value] null shows a dash (no data yet);
/// [badge] is a tiny tag in the corner, e.g. "Login".
class KpiCard extends StatelessWidget {
  static const double height = 142;

  final IconData icon;
  final Color accent;
  final String caption;
  final int? value;
  final String? badge;

  const KpiCard({
    super.key,
    required this.icon,
    required this.accent,
    required this.caption,
    required this.value,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    const numberStyle = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 28,
      height: 1.1,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.8,
      color: AppColors.brandNavy,
    );

    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.brandLine),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.08),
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
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const Spacer(),
              if (badge != null) _badge(badge!),
            ],
          ),
          const Spacer(),
          value == null
              ? const Text('—', style: numberStyle)
              : CountUpText(value: value!, style: numberStyle),
          const SizedBox(height: 4),
          Text(
            caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.label.copyWith(
              color: AppColors.brandInk,
              fontSize: 11.5,
              height: 1.25,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTextStyles.label.copyWith(
          color: const Color(0xFF9A6200),
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
