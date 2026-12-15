import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/fuzzy_value.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/system_bars.dart';
import '../core/time_format.dart';
import '../models/api_result.dart';
import '../models/rtdas_series.dart';
import '../models/station_forecast.dart';
import '../models/station_style.dart';
import '../services/stations_service.dart';
import '../widgets/status_bar_scrim.dart';
import '../widgets/empty_state.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/section_header.dart';
import '../widgets/settings_card.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/station_detail_hero.dart';
import '../widgets/station_location_map.dart';
import '../widgets/station_metric_tile.dart';
import '../widgets/time_series_chart.dart';

/// One forecasting station's page: the same navy header as the RTDAS station
/// page, the peak and average flow, the flow-rate forecast chart, the
/// location and the gauge information. Opened from the Forecasting Stations
/// layer on the map.
class ForecastStationDetailScreen extends StatefulWidget {
  final String stationName;
  final double lat;
  final double lng;
  final Map<String, dynamic> props;

  const ForecastStationDetailScreen({
    super.key,
    required this.stationName,
    this.lat = 0,
    this.lng = 0,
    this.props = const {},
  });

  @override
  State<ForecastStationDetailScreen> createState() =>
      _ForecastStationDetailScreenState();
}

class _ForecastStationDetailScreenState
    extends State<ForecastStationDetailScreen> {
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<StationForecastRecord> _records = const [];

  StationDetailTexts get _texts => activeConfig.stations.detail;

  /// Forecast stations use one icon and colour (they are not a sensor kind).
  static const StationStyle _style = StationStyle(
    Icons.trending_up_rounded,
    AppColors.brandBlue,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final hadData = _records.isNotEmpty;
    setState(() {
      if (hadData) {
        _refreshing = true;
      } else {
        _loading = true;
      }
      _error = null;
    });
    final ApiResult res = await fetchStationForecast(widget.stationName);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _refreshing = false;
      if (res.ok) {
        _records = parseStationForecast(res.data);
      } else if (!hadData) {
        _error = res.error ?? _texts.loadErrorTitle;
      }
    });
  }

  /// The forecast points that have both a time and a value.
  List<RtdasPoint> get _points => [
    for (final r in _records)
      if (r.time != null && r.value != null)
        RtdasPoint(r.time!.toLocal(), r.value!),
  ];

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: appSystemBars,
      child: Scaffold(
        backgroundColor: AppColors.brandCanvas,
        body: StatusBarScrim(
          child: RefreshIndicator(
            color: AppColors.brandBlue,
            edgeOffset: topInset + 8,
            onRefresh: _load,
            child: ListView(
              padding: EdgeInsets.zero,
              physics: const AlwaysScrollableScrollPhysics(),
              children: _children(),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _children() {
    final points = _points;

    if (_loading && _records.isEmpty) {
      return [
        _hero(overlap: _tileSkeleton()),
        const SizedBox(height: 28),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              SkeletonBox(height: 56, radius: 20),
              SizedBox(height: 18),
              SkeletonBox(height: 280, radius: 22),
            ],
          ),
        ),
      ];
    }

    if (_error != null && _records.isEmpty) {
      return [
        _hero(),
        SizedBox(
          height: 360,
          child: EmptyState(
            icon: Icons.cloud_off_rounded,
            title: _texts.loadErrorTitle,
            message: _error!,
            actionLabel: _texts.retry,
            onAction: _load,
          ),
        ),
        ..._lowerSections(startDelay: 100),
      ];
    }

    if (points.isEmpty) {
      return [
        _hero(),
        SizedBox(
          height: 300,
          child: EmptyState(
            icon: Icons.trending_flat_rounded,
            title: _texts.forecastNoDataTitle,
            message: _texts.forecastNoDataMessage,
          ),
        ),
        ..._lowerSections(startDelay: 100),
      ];
    }

    return [
      _hero(overlap: _tiles(points)),
      const SizedBox(height: 28),
      _section(
        delay: 200,
        title: _texts.forecastChartTitle,
        subtitle: _texts.forecastChartSubtitle.replaceFirst(
          '{n}',
          '${points.length}',
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(8, 20, 16, 10),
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
          child: TimeSeriesChart(
            yUnit: 'm³/s',
            height: 260,
            zeroBased: true,
            series: [
              ChartSeries(
                label: 'Flow Rate',
                color: AppColors.brandBlue,
                unit: 'm³/s',
                filled: true,
                points: [
                  for (final p in thinOut(points, 220))
                    ChartPoint(p.time, p.value),
                ],
              ),
            ],
          ),
        ),
      ),
      ..._lowerSections(startDelay: 300),
    ];
  }

  /// Location map and gauge information.
  List<Widget> _lowerSections({required int startDelay}) {
    final hasLocation = widget.lat != 0 || widget.lng != 0;
    final rows = _gaugeRows();
    return [
      if (hasLocation)
        _section(
          delay: startDelay,
          title: _texts.locationTitle,
          child: StationLocationMap(
            lat: widget.lat,
            lng: widget.lng,
            color: AppColors.brandBlue,
          ),
        ),
      if (rows.isNotEmpty)
        _section(
          delay: startDelay + 100,
          title: _texts.gaugeInfoTitle,
          child: SettingsCard(children: rows),
        ),
    ];
  }

  Widget _section({
    required int delay,
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      child: FadeSlideIn(
        delay: Duration(milliseconds: delay),
        offsetY: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: title, subtitle: subtitle),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Header and the two numbers
  // ---------------------------------------------------------------------------

  Widget _hero({Widget? overlap}) {
    return StationDetailHero(
      name: widget.stationName.isEmpty ? 'Station' : widget.stationName,
      subtitle: _texts.forecastKind,
      style: _style,
      typeParts: const ['Forecast'],
      refreshing: _refreshing || (_loading && _records.isEmpty),
      onBack: () => Navigator.of(context).maybePop(),
      onRefresh: _load,
      overlap: overlap,
    );
  }

  Widget _tileSkeleton() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: SkeletonBox(height: StationMetricTile.height, radius: 22),
          ),
          SizedBox(width: 12),
          Expanded(
            child: SkeletonBox(height: StationMetricTile.height, radius: 22),
          ),
        ],
      ),
    );
  }

  /// Peak flow and average flow, with a small trend line each.
  Widget _tiles(List<RtdasPoint> points) {
    var peak = points.first;
    for (final p in points) {
      if (p.value > peak.value) peak = p;
    }
    final average = averageOf(points);
    final spark = [for (final p in thinOut(points, 48)) p.value];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: FadeSlideIn(
              child: StationMetricTile(
                label: _texts.forecastPeakLabel,
                icon: Icons.trending_up_rounded,
                color: AppColors.danger,
                value: peak.value,
                decimals: 2,
                unit: 'm³/s',
                note: _texts.forecastPeakNote.replaceFirst(
                  '{time}',
                  shortDateTime(peak.time),
                ),
                spark: spark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FadeSlideIn(
              delay: const Duration(milliseconds: 80),
              child: StationMetricTile(
                label: _texts.forecastAvgLabel,
                icon: Icons.stacked_line_chart_rounded,
                color: AppColors.brandBlue,
                value: average,
                decimals: 2,
                unit: 'm³/s',
                note: _texts.forecastAvgNote.replaceFirst(
                  '{n}',
                  '${points.length}',
                ),
                spark: spark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Gauge information
  // ---------------------------------------------------------------------------

  List<Widget> _gaugeRows() {
    final p = widget.props;
    final entries = <_GaugeField>[
      _GaugeField(
        'River',
        ['River', 'river', 'ReachName', 'reach_name'],
        Icons.waves_rounded,
        const Color(0xFF6366F1),
      ),
      _GaugeField(
        'Basin',
        ['Basin', 'basin'],
        Icons.water_rounded,
        AppColors.brandTeal,
      ),
      _GaugeField(
        'District',
        ['District', 'district'],
        Icons.map_outlined,
        const Color(0xFFE07E2F),
      ),
      _GaugeField(
        'Division',
        ['Division', 'division'],
        Icons.apartment_rounded,
        AppColors.brandBlue,
      ),
      _GaugeField(
        'Zero Gauge',
        ['zero_gauge', 'ZG', 'Zero Gauge'],
        Icons.straighten_rounded,
        AppColors.brandInkSoft,
      ),
      _GaugeField(
        'Warning Level',
        ['Alert Level', 'WL', 'warning_level', 'Warning Level'],
        Icons.warning_amber_rounded,
        AppColors.warning,
      ),
      _GaugeField(
        'Danger Level',
        ['Danger Level', 'DL', 'danger_level', 'critical_level'],
        Icons.error_outline_rounded,
        AppColors.danger,
      ),
      _GaugeField(
        'HFL',
        ['High Flood Level', 'HFL', 'hfl'],
        Icons.flood_rounded,
        AppColors.brandBlue,
      ),
    ];

    return [
      for (final f in entries)
        if (fuzzyValue(p, f.keys).isNotEmpty)
          SettingsRow(
            icon: f.icon,
            iconColor: f.color,
            title: f.label,
            subtitle: fuzzyValue(p, f.keys),
            valueRow: true,
          ),
    ];
  }
}

/// A gauge-information field: its label, the property names it may be stored
/// under, and how it looks.
class _GaugeField {
  final String label;
  final List<String> keys;
  final IconData icon;
  final Color color;

  const _GaugeField(this.label, this.keys, this.icon, this.color);
}
