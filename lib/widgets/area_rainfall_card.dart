import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../core/time_format.dart';
import '../models/area_rainfall.dart';
import '../models/rain_area.dart';
import '../services/area_rainfall_service.dart';
import 'layer_tab_bar.dart';
import 'map_bottom_card.dart';
import 'rain_steps_chart.dart';

/// The card at the bottom of the map for a tapped basin or catchment: the
/// forecast rain over the whole area for the next 2 days, from a weather
/// model the user picks (ICON / GFS / ECMWF), like the web portal.
///
/// The card reads the forecast itself; the Map screen only says which area.
class AreaRainfallCard extends StatefulWidget {
  final RainArea area;
  final RainTexts texts;
  final VoidCallback onClose;

  const AreaRainfallCard({
    super.key,
    required this.area,
    required this.texts,
    required this.onClose,
  });

  @override
  State<AreaRainfallCard> createState() => _AreaRainfallCardState();
}

class _AreaRainfallCardState extends State<AreaRainfallCard> {
  String _model = defaultRainModelId;
  AreaRainfall? _rainfall;
  bool _loading = true;
  bool _failed = false;
  int _request = 0; // so an old, slow answer is ignored

  RainTexts get _texts => widget.texts;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final rainfall = await fetchAreaRainfall(widget.area, _model);
    if (!mounted || request != _request) return;
    setState(() {
      _loading = false;
      _rainfall = rainfall;
      _failed = rainfall == null || rainfall.steps.isEmpty;
    });
  }

  void _pickModel(int index) {
    _model = defaultRainModels[index].id;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.45;
    return MapBottomCard(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _titleRow(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.sm),
                    _modelPicker(),
                    const SizedBox(height: AppSpacing.md),
                    _body(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _titleRow() {
    return Row(
      children: [
        Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            color: AppColors.brandBlue.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: const Icon(
            Icons.thunderstorm_rounded,
            size: 19,
            color: AppColors.brandBlue,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _texts.cardTitle.toUpperCase(),
                style: AppTextStyles.label.copyWith(
                  fontSize: 10.5,
                  color: AppColors.brandBlue,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                widget.area.name,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        MapCardIconButton(
          icon: Icons.close_rounded,
          tooltip: _texts.close,
          onPressed: widget.onClose,
        ),
      ],
    );
  }

  Widget _modelPicker() {
    final index = defaultRainModels.indexWhere((m) => m.id == _model);
    return LayerTabBar(
      labels: [for (final m in defaultRainModels) m.label],
      icons: const [],
      selectedIndex: index,
      onChanged: _pickModel,
    );
  }

  Widget _body() {
    final rainfall = _rainfall;
    if (_loading) return _message(_texts.loading, busy: true);
    if (_failed || rainfall == null) return _errorRow();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _totals(rainfall),
        const SizedBox(height: AppSpacing.md),
        Text(
          _texts.chartTitle,
          style: AppTextStyles.label.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        RainStepsChart(rainfall: rainfall),
      ],
    );
  }

  /// The area's size, then the total rain and water volume for each span.
  /// Two tiles per row.
  Widget _totals(AreaRainfall rainfall) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - AppSpacing.sm) / 2;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _tile(
              width,
              _texts.areaLabel,
              '${_number(rainfall.areaKm2, 2)} ${_texts.areaUnit}',
              null,
            ),
            for (final hours in rainSumHours) _sumTile(width, rainfall, hours),
          ],
        );
      },
    );
  }

  Widget _sumTile(double width, AreaRainfall rainfall, int hours) {
    final rain = rainfall.rainForHours(hours);
    final volume = rainfall.volumeMcm(rain);
    return _tile(
      width,
      _sumLabel(rainfall, hours),
      '${rain.toStringAsFixed(1)} ${_texts.rainUnit}',
      '${volume.toStringAsFixed(2)} ${_texts.volumeUnit}',
      highlight: rain >= 0.1,
    );
  }

  /// "Day 1 (24 h)", "Days 1 + 2 (48 h)", or "Next 3 h · 08:30-11:30".
  String _sumLabel(AreaRainfall rainfall, int hours) {
    if (hours == 24) return _texts.dayOneLabel;
    if (hours == 48) return _texts.twoDaysLabel;
    final label = _texts.sumLabel.replaceAll('{h}', '$hours');
    if (rainfall.steps.isEmpty) return label;
    final start = rainfall.steps.first.time.toLocal();
    final end = start.add(Duration(hours: hours));
    return '$label · ${clockTime(start)}-${clockTime(end)}';
  }

  Widget _tile(
    double width,
    String label,
    String value,
    String? note, {
    bool highlight = false,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.brandBlue.withValues(alpha: 0.08)
            : AppColors.brandCanvas,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.label.copyWith(
              fontSize: 10.5,
              color: AppColors.textMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: highlight ? AppColors.brandBlue : AppColors.textPrimary,
            ),
          ),
          if (note != null)
            Text(
              note,
              style: AppTextStyles.label.copyWith(
                fontSize: 10.5,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _message(String text, {bool busy = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          if (busy) ...[
            const SizedBox(
              height: 16,
              width: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorRow() {
    return Row(
      children: [
        Expanded(child: _message(_texts.error)),
        TextButton(onPressed: _load, child: Text(_texts.retry)),
      ],
    );
  }

  /// A number with thousands commas: 1305.59 -> "1,305.59".
  String _number(double value, int decimals) {
    final text = value.toStringAsFixed(decimals);
    final parts = text.split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return parts.length > 1 ? '$whole.${parts[1]}' : whole;
  }
}
