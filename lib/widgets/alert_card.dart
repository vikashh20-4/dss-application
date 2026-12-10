import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/alert_record.dart';

/// One alert in the Alerts list. A coloured stripe down the left edge and a
/// tinted icon show how serious it is; the time, station and description sit
/// beside it, with the severity label at the bottom.
class AlertCard extends StatelessWidget {
  final AlertRecord data;

  const AlertCard(this.data, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = severityColor(data.severity);
    final label = severityLabel(data.severity, activeConfig.alerts);

    return Container(
      clipBehavior: Clip.antiAlias, // so the stripe follows the rounded corner
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.brandLine),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 5, color: color), // the severity stripe
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _iconTile(color),
                    const SizedBox(width: 12),
                    Expanded(child: _details(color, label)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconTile(Color color) {
    return Container(
      height: 44,
      width: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(severityIcon(data.severity), size: 23, color: color),
    );
  }

  Widget _details(Color color, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                data.title,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.brandNavy,
                  fontWeight: FontWeight.w600,
                  fontSize: 15.5,
                  height: 1.25,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _timeChip(),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            const Icon(Icons.sensors_rounded,
                size: 14, color: AppColors.brandInkSoft),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                data.station,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.brandInk,
                  fontSize: 12.5,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          data.description,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.brandInk,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        _severityPill(color, label),
      ],
    );
  }

  Widget _timeChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.brandCanvas,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule_rounded,
              size: 12, color: AppColors.brandInkSoft),
          const SizedBox(width: 4),
          Text(
            data.time,
            style: AppTextStyles.label.copyWith(
              color: AppColors.brandInkSoft,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _severityPill(Color color, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 6,
            width: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.label.copyWith(
              color: severityTextColor(data.severity),
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
