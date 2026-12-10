import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../models/weather.dart';

/// The point forecast table shown on the map after tapping a location.
///
/// It lays out the forecast like the web app: a fixed label column on the left
/// (Hours / Temp / Rain / Wind) and one horizontally-scrollable column per
/// 3-hour step. The step closest to [selectedTime] is highlighted so it lines
/// up with the time slider. All labels and units come from config.
class WeatherForecastTable extends StatelessWidget {
  final LatLng point;
  final List<WeatherPoint> forecast; // chronological
  final DateTime selectedTime;
  final bool loading;
  final bool failed;
  final WeatherTexts texts;
  final VoidCallback onClose;

  const WeatherForecastTable({
    super.key,
    required this.point,
    required this.forecast,
    required this.selectedTime,
    required this.loading,
    required this.failed,
    required this.texts,
    required this.onClose,
  });

  static const double _cellWidth = 52;
  static const double _labelWidth = 92;
  static const double _rowHeight = 30;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 6,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            const SizedBox(height: AppSpacing.sm),
            _body(),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        const Icon(Icons.cloud, size: 18, color: AppColors.info),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(texts.panelTitle,
                  style: AppTextStyles.bodyLarge
                      .copyWith(fontWeight: FontWeight.w700)),
              Text(
                '${point.latitude.toStringAsFixed(3)}, '
                '${point.longitude.toStringAsFixed(3)}',
                style:
                    AppTextStyles.label.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: onClose,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _body() {
    if (loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(texts.loadingLabel, style: AppTextStyles.bodySmall),
          ],
        ),
      );
    }
    if (failed || forecast.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            const Icon(Icons.cloud_off, size: 18, color: AppColors.textMuted),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child:
                  Text(texts.unavailableLabel, style: AppTextStyles.bodySmall),
            ),
          ],
        ),
      );
    }

    final highlight = _nearestIndex();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Fixed label column.
        SizedBox(
          width: _labelWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _labelCell(texts.timeHeading),
              _labelCell('${texts.temperatureLabel} (${texts.tempUnit})'),
              _labelCell('${texts.rainfallLabel} (${texts.rainUnit})'),
              _labelCell('${texts.windLabel} (${texts.windUnit})'),
            ],
          ),
        ),
        // Scrollable data columns.
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < forecast.length; i++)
                  _dataColumn(forecast[i], i == highlight),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _labelCell(String text) {
    return SizedBox(
      height: _rowHeight,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: AppTextStyles.label.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _dataColumn(WeatherPoint p, bool highlighted) {
    return Container(
      width: _cellWidth,
      decoration: BoxDecoration(
        color: highlighted ? AppColors.accentSoft : null,
        border: Border(left: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Column(
        children: [
          _dataCell(_hourLabel(p.time),
              bold: highlighted, color: AppColors.textSecondary),
          _dataCell(_num(p.temperature), bold: true),
          _dataCell(_num(p.rainfall),
              color: (p.rainfall ?? 0) > 0 ? AppColors.info : AppColors.textMuted,
              bold: (p.rainfall ?? 0) > 0),
          _dataCell(_num(p.windSpeed),
              color: (p.windSpeed ?? 0) > 20
                  ? AppColors.warning
                  : AppColors.textPrimary,
              bold: (p.windSpeed ?? 0) > 20),
        ],
      ),
    );
  }

  Widget _dataCell(String text, {bool bold = false, Color? color}) {
    return SizedBox(
      height: _rowHeight,
      child: Center(
        child: Text(
          text,
          style: AppTextStyles.bodySmall.copyWith(
            color: color ?? AppColors.textPrimary,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  String _num(double? v) => v == null ? '—' : v.toStringAsFixed(1);

  /// "11AM" in local time.
  String _hourLabel(DateTime? t) {
    if (t == null) return '—';
    final local = t.toLocal();
    final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final ampm = local.hour < 12 ? 'AM' : 'PM';
    return '$h$ampm';
  }

  /// Index of the step whose time is nearest the selected slider time.
  int _nearestIndex() {
    final focus = selectedTime.toUtc();
    int best = 0;
    int? bestGap;
    for (var i = 0; i < forecast.length; i++) {
      final t = forecast[i].time;
      if (t == null) continue;
      final gap = t.toUtc().difference(focus).inMinutes.abs();
      if (bestGap == null || gap < bestGap) {
        bestGap = gap;
        best = i;
      }
    }
    return best;
  }
}
