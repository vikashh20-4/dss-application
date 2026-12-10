import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/alert_record.dart';
import 'count_up_text.dart';

/// A card that sums up the alerts: three big counts (critical, warning, info)
/// and one bar split into those colours that grows in from the left.
class SeveritySummary extends StatelessWidget {
  final Map<AlertSeverity, int> counts;

  const SeveritySummary({super.key, required this.counts});

  static const List<AlertSeverity> _order = [
    AlertSeverity.critical,
    AlertSeverity.warning,
    AlertSeverity.info,
  ];

  @override
  Widget build(BuildContext context) {
    final texts = activeConfig.alerts;
    final total = counts.values.fold<int>(0, (a, b) => a + b);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
        children: [
          Row(
            children: [
              for (final s in _order)
                Expanded(child: _stat(s, texts, counts[s] ?? 0)),
            ],
          ),
          const SizedBox(height: 16),
          _bar(total),
        ],
      ),
    );
  }

  Widget _stat(AlertSeverity severity, AlertsTexts texts, int count) {
    final color = severityColor(severity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CountUpText(
          value: count,
          duration: const Duration(milliseconds: 900),
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 30,
            height: 1.1,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.9,
            color: AppColors.brandNavy,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Container(
              height: 8,
              width: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              severityLabel(severity, texts),
              style: AppTextStyles.label.copyWith(
                color: AppColors.brandInk,
                fontSize: 12,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// One bar split into the three colours, in proportion to the counts.
  Widget _bar(int total) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 10,
        color: AppColors.brandCanvas,
        alignment: Alignment.centerLeft,
        child: total == 0
            ? const SizedBox.shrink()
            : TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => FractionallySizedBox(
                  widthFactor: v,
                  child: Row(
                    children: [
                      for (final s in _order)
                        if ((counts[s] ?? 0) > 0)
                          Expanded(
                            flex: counts[s]!,
                            child: Container(
                              margin: const EdgeInsets.only(right: 2),
                              color: severityColor(s),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
