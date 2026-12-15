import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../core/time_format.dart';
import '../models/geo_point.dart';
import '../models/live_reading.dart';
import '../models/rtdas_data.dart';
import '../services/live_reading_service.dart';
import 'map_bottom_card.dart';
import 'station_badge.dart';

/// The card at the bottom of the map for a tapped point (a dam, a gauge, an
/// RTDAS station, ...): what it is, its name, the newest live reading and
/// buttons to open its forecast or its station data.
///
/// Like the side panel of the web portal. The card reads the live values
/// itself, so the Map screen only says which point is open.
class MapPointPopup extends StatefulWidget {
  final MapLayerConfig layer;
  final GeoPoint point;
  final PointPopupTexts texts;
  final VoidCallback onClose;
  final VoidCallback? onOpenForecast; // null = no Forecast button
  final void Function(LiveReadingLink link)? onOpenStation;

  const MapPointPopup({
    super.key,
    required this.layer,
    required this.point,
    required this.texts,
    required this.onClose,
    this.onOpenForecast,
    this.onOpenStation,
  });

  @override
  State<MapPointPopup> createState() => _MapPointPopupState();
}

class _MapPointPopupState extends State<MapPointPopup> {
  LiveReadingLink? _link;
  LiveReading? _reading;
  bool _loading = false;

  PointPopupTexts get _texts => widget.texts;

  @override
  void initState() {
    super.initState();
    _link = liveLinkFor(widget.layer, widget.point);
    _loadReading();
  }

  Future<void> _loadReading() async {
    final link = _link;
    if (link == null) return;
    setState(() => _loading = true);
    final reading = await fetchLiveReading(link);
    if (!mounted) return;
    setState(() {
      _reading = reading;
      _loading = false;
    });
  }

  bool get _isBadgeLayer =>
      widget.layer.markerStyle == PointMarkerStyle.stationBadge;

  @override
  Widget build(BuildContext context) {
    return MapBottomCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_titleRow(), if (_link != null) _liveArea(), _buttons()],
      ),
    );
  }

  /// Marker icon, "Dam" + name, and the close button.
  Widget _titleRow() {
    final name = widget.point.name.isEmpty
        ? widget.layer.title
        // Some names in the data have double spaces ("Gautami  Dam").
        : widget.point.name.replaceAll(RegExp(r'\s+'), ' ').trim();
    return Row(
      children: [
        _leadingIcon(),
        const SizedBox(width: AppSpacing.md - 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _kindLabel(),
                style: AppTextStyles.label.copyWith(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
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

  Widget _leadingIcon() {
    if (_isBadgeLayer) {
      return StationBadge(kind: stationKindOf(widget.point.name), size: 32);
    }
    return Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: widget.layer.color,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
      ),
    );
  }

  /// "Dam" / "River gauge" for forecast points, else the layer's name.
  String _kindLabel() {
    if (!_isBadgeLayer) return widget.layer.title;
    return stationKindOf(widget.point.name) == StationKind.dam
        ? _texts.damLabel
        : _texts.gaugeLabel;
  }

  /// The "Live RTDAS" badge, the time, the level and the gates.
  Widget _liveArea() {
    final reading = _reading;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, right: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _liveBadge(),
              const SizedBox(width: AppSpacing.sm),
              if (reading?.time != null)
                Text(
                  shortDateTime(reading!.time!),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_loading)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (reading == null || reading.isEmpty)
            Text(_texts.noLiveReading, style: AppTextStyles.bodySmall)
          else
            _readingRow(reading),
        ],
      ),
    );
  }

  Widget _liveBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.featureFill,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.emerald,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            _texts.liveBadge,
            style: AppTextStyles.label.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.emeraldDark,
            ),
          ),
        ],
      ),
    );
  }

  /// "Level 692.855 m" and, for a dam, "Gates All 3 closed".
  Widget _readingRow(LiveReading reading) {
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.xs,
      children: [
        if (reading.value != null)
          _fact(_valueLabel(reading.valueKey), _valueText(reading)),
        if (reading.totalGates > 0)
          _fact(_texts.gatesLabel, _gatesText(reading)),
      ],
    );
  }

  Widget _fact(String label, String value) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$label  ', style: AppTextStyles.bodySmall),
          TextSpan(
            text: value,
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  String _valueLabel(String key) {
    if (key == 'water_level') return _texts.levelLabel;
    return RtdasParam.of(key, 0).label;
  }

  /// Water levels keep 3 decimals like the portal; other readings keep 1.
  String _valueText(LiveReading reading) {
    final param = RtdasParam.of(reading.valueKey, 0);
    final digits = reading.valueKey == 'water_level' ? 3 : 1;
    final unit = param.unit.isEmpty ? '' : ' ${param.unit}';
    return '${reading.value!.toStringAsFixed(digits)}$unit';
  }

  /// "All 3 closed", or "1 of 3 open (G2 0.50 m)".
  String _gatesText(LiveReading reading) {
    final total = '${reading.totalGates}';
    if (reading.gates.isEmpty) return _texts.noGateData;
    final open = reading.openGates;
    if (open.isEmpty) return _texts.allGatesClosed.replaceAll('{n}', total);
    final list = open
        .map((g) => '${g.name} ${g.metres.toStringAsFixed(2)} m')
        .join(', ');
    final summary = _texts.someGatesOpen
        .replaceAll('{open}', '${open.length}')
        .replaceAll('{n}', total);
    return '$summary ($list)';
  }

  /// "Forecast" and "Station data", when they apply to this point.
  Widget _buttons() {
    final link = _link;
    final openStation = widget.onOpenStation;
    final openForecast = widget.onOpenForecast;
    final showStation = link != null && openStation != null;
    if (openForecast == null && !showStation) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, right: AppSpacing.sm),
      child: Row(
        children: [
          if (openForecast != null)
            Expanded(
              child: FilledButton.icon(
                onPressed: openForecast,
                icon: const Icon(Icons.trending_up_rounded, size: 18),
                label: Text(_texts.openForecast),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
              ),
            ),
          if (openForecast != null && showStation)
            const SizedBox(width: AppSpacing.sm),
          if (showStation)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => openStation(link),
                icon: const Icon(Icons.show_chart_rounded, size: 18),
                label: Text(_texts.openStation),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
