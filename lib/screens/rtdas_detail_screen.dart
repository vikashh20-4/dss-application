import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/favourites_store.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/system_bars.dart';
import '../core/theme/app_text_styles.dart';
import '../core/time_format.dart';
import '../models/rtdas_data.dart';
import '../models/rtdas_series.dart';
import '../models/station_style.dart';
import '../services/rtdas_service.dart';
import '../widgets/brand_filter_chip.dart';
import '../widgets/empty_state.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/gate_meters.dart';
import '../widgets/recent_readings.dart';
import '../widgets/section_header.dart';
import '../widgets/settings_card.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/station_detail_hero.dart';
import '../widgets/station_location_map.dart';
import '../widgets/station_metric_tile.dart';
import '../widgets/station_stat_card.dart';
import '../widgets/time_series_chart.dart';

/// One RTDAS station's data page. A navy header (name, kind, freshness), the
/// latest numbers floating over its edge, then gate openings, trends, a
/// summary, recent readings, the location and the station details. Everything
/// animates in. Opened from the map, the Stations list or the Home favourites.
class RtdasDetailScreen extends StatefulWidget {
  final String stationId;
  final String stationName;
  final String stationType;
  final String project;
  final double lat;
  final double lng;

  const RtdasDetailScreen({
    super.key,
    required this.stationId,
    required this.stationName,
    required this.stationType,
    this.project = '',
    this.lat = 0,
    this.lng = 0,
  });

  @override
  State<RtdasDetailScreen> createState() => _RtdasDetailScreenState();
}

class _RtdasDetailScreenState extends State<RtdasDetailScreen> {
  /// The chip that charts every gate that has ever opened.
  static const String _gatesChip = '_gates';

  /// Colours for the gate lines (one per gate).
  static const List<Color> _gatePalette = [
    Color(0xFF0E7FD6),
    Color(0xFF1FA596),
    Color(0xFF6366F1),
    Color(0xFFE07E2F),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF0EA5E9),
    Color(0xFF84CC16),
  ];

  bool _loading = true; // first load: show the placeholders
  bool _refreshing = false; // later loads: keep the content, spin the button
  String? _error;
  RtdasStationReadings? _readings;

  RtdasRange _range = RtdasRange.d7;
  final Set<String> _selected = {}; // chart chips that are on

  StationDetailTexts get _texts => activeConfig.stations.detail;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ---------------------------------------------------------------------------
  // Loading
  // ---------------------------------------------------------------------------

  Future<void> _load() async {
    final hadData = _readings != null;
    setState(() {
      if (hadData) {
        _refreshing = true;
      } else {
        _loading = true;
      }
      _error = null;
    });

    final result =
        await fetchRtdasHistorical(widget.stationId, widget.stationType);
    if (!mounted) return;

    if (!result.ok) {
      setState(() {
        _loading = false;
        _refreshing = false;
        if (!hadData) _error = result.error ?? _texts.loadErrorTitle;
      });
      if (hadData) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.error ?? _texts.loadErrorTitle)),
        );
      }
      return;
    }

    final readings =
        RtdasStationReadings.from(RtdasData.fromJson(result.data));
    setState(() {
      _readings = readings;
      _loading = false;
      _refreshing = false;
      // Start with the first parameter charted (only the first time).
      _selected.removeWhere((id) => !_chipIds(readings).contains(id));
      if (_selected.isEmpty) {
        final ids = _chipIds(readings);
        if (ids.isNotEmpty) _selected.add(ids.first);
      }
    });
  }

  /// The ids of the chart chips for these readings.
  List<String> _chipIds(RtdasStationReadings r) => [
        for (final s in r.series) s.param.key,
        if (r.activeGates.isNotEmpty) _gatesChip,
      ];

  /// Chips of the same group can be charted together (same kind of number).
  String _groupOf(String id) {
    if (id == _gatesChip) return 'gates';
    if (RtdasParam.isRainKey(id)) return 'rain';
    return id;
  }

  void _toggleChip(String id) {
    setState(() {
      if (_selected.contains(id)) {
        if (_selected.length > 1) _selected.remove(id); // keep at least one
      } else if (_selected.every((s) => _groupOf(s) == _groupOf(id))) {
        _selected.add(id);
      } else {
        _selected
          ..clear()
          ..add(id);
      }
    });
  }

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
        body: Stack(
          children: [
            RefreshIndicator(
              color: AppColors.brandBlue,
              edgeOffset: topInset + 8,
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.zero,
                physics: const AlwaysScrollableScrollPhysics(),
                children: _children(),
              ),
            ),
            // A navy strip behind the status bar, so its icons stay readable
            // when the page scrolls underneath.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset,
              child: const ColoredBox(color: AppColors.brandNavyDeep),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _children() {
    final readings = _readings;

    // First load: the header with placeholders.
    if (_loading && readings == null) {
      return [
        _hero(null, overlap: _tileSkeleton()),
        const SizedBox(height: 28),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              SkeletonBox(height: 56, radius: 20),
              SizedBox(height: 18),
              SkeletonBox(height: 280, radius: 22),
              SizedBox(height: 18),
              SkeletonBox(height: 150, radius: 22),
            ],
          ),
        ),
      ];
    }

    // Could not load at all.
    if (readings == null) {
      return [
        _hero(null),
        SizedBox(
          height: 360,
          child: EmptyState(
            icon: Icons.cloud_off_rounded,
            title: _texts.loadErrorTitle,
            message: _error ?? '',
            actionLabel: _texts.retry,
            onAction: _load,
          ),
        ),
      ];
    }

    // Loaded, but the station has not reported anything.
    if (readings.isEmpty) {
      return [
        _hero(readings),
        SizedBox(
          height: 300,
          child: EmptyState(
            icon: Icons.sensors_off_rounded,
            title: _texts.noDataTitle,
            message: _texts.noDataMessage,
          ),
        ),
        ..._lowerSections(readings, startDelay: 100),
      ];
    }

    // Loaded with data: everything.
    return [
      _hero(readings, overlap: _tiles(readings)),
      const SizedBox(height: 28),
      if (readings.activeGates.isNotEmpty)
        _section(
          delay: 200,
          title: _texts.gatesTitle,
          child: GateMeters(
            gates: readings.activeGates,
            openCount: readings.openGateCount,
            totalGates: readings.gates.length,
            summary: readings.openGateCount == 0
                ? _texts.gatesAllClosed
                : _texts.gatesOpenFormat
                    .replaceFirst('{open}', '${readings.openGateCount}')
                    .replaceFirst('{total}', '${readings.gates.length}'),
          ),
        ),
      _section(
        delay: 300,
        title: _texts.trendsTitle,
        subtitle: _texts.trendsSubtitle
            .replaceFirst('{n}', '${readings.readingCount}'),
        child: _trends(readings),
      ),
      if (readings.series.isNotEmpty)
        _section(
          delay: 400,
          title: _texts.summaryTitle,
          subtitle: _texts.summarySubtitle,
          child: Column(
            children: [
              for (var i = 0; i < readings.series.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                StationStatCard(
                  series: readings.series[i],
                  range: _range,
                  texts: _texts,
                ),
              ],
            ],
          ),
        ),
      _section(
        delay: 500,
        title: _texts.readingsTitle,
        subtitle: _texts.readingsSubtitle,
        child: RecentReadings(readings: readings, texts: _texts),
      ),
      ..._lowerSections(readings, startDelay: 600),
      const SizedBox(height: 4),
    ];
  }

  /// Location map and station details (shown even when there is no data).
  List<Widget> _lowerSections(RtdasStationReadings readings,
      {required int startDelay}) {
    final hasLocation = widget.lat != 0 || widget.lng != 0;
    return [
      if (hasLocation)
        _section(
          delay: startDelay,
          title: _texts.locationTitle,
          child: StationLocationMap(
            lat: widget.lat,
            lng: widget.lng,
            color: stationStyleFor(widget.stationType).color,
          ),
        ),
      _section(
        delay: startDelay + 100,
        title: _texts.infoTitle,
        child: _infoCard(readings),
      ),
    ];
  }

  /// A titled section that fades in after [delay] milliseconds.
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
  // Header
  // ---------------------------------------------------------------------------

  Widget _hero(RtdasStationReadings? readings, {Widget? overlap}) {
    final style = stationStyleFor(widget.stationType);
    final subtitle = widget.project.isEmpty
        ? 'ID ${widget.stationId}'
        : 'ID ${widget.stationId}  ·  ${widget.project}';

    return ListenableBuilder(
      listenable: FavouritesStore.instance,
      builder: (context, _) => StationDetailHero(
        name: widget.stationName.isEmpty ? 'Station' : widget.stationName,
        subtitle: subtitle,
        style: style,
        typeParts: stationTypeParts(widget.stationType),
        statusPill: _freshnessPill(readings?.lastTime),
        isFavourite: FavouritesStore.instance.isFavourite(widget.stationId),
        refreshing: _refreshing || (_loading && readings == null),
        onBack: () => Navigator.of(context).maybePop(),
        onRefresh: _load,
        onToggleFavourite: () =>
            FavouritesStore.instance.toggle(widget.stationId),
        overlap: overlap,
      ),
    );
  }

  /// "Live · 12 min ago": how fresh the newest reading is.
  Widget? _freshnessPill(DateTime? last) {
    if (last == null) return null;
    final age = DateTime.now().difference(last);
    final String label;
    final Color dot;
    if (age <= const Duration(hours: 3)) {
      label = _texts.liveLabel;
      dot = AppColors.brandTeal;
    } else if (age <= const Duration(hours: 24)) {
      label = _texts.delayedLabel;
      dot = AppColors.warning;
    } else {
      label = _texts.offlineLabel;
      dot = const Color(0xFFF87171);
    }
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 7,
            width: 7,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(
            '$label · ${timeAgo(last)}',
            style: AppTextStyles.label.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // The latest numbers (floating over the header)
  // ---------------------------------------------------------------------------

  Widget _tileSkeleton() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
              child: SkeletonBox(height: StationMetricTile.height, radius: 22)),
          SizedBox(width: 12),
          Expanded(
              child: SkeletonBox(height: StationMetricTile.height, radius: 22)),
        ],
      ),
    );
  }

  Widget _tiles(RtdasStationReadings r) {
    final tiles = <Widget>[
      for (final s in r.series) _metricTile(s),
      if (r.gateTotal != null) _gatesTile(r),
    ];

    // One or two tiles share the width; more than two scroll sideways.
    if (tiles.length <= 2) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: FadeSlideIn(
                  delay: Duration(milliseconds: 80 * i),
                  child: tiles[i],
                ),
              ),
            ],
          ],
        ),
      );
    }
    return SizedBox(
      height: StationMetricTile.height + 16, // room for the shadows
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        clipBehavior: Clip.none,
        itemCount: tiles.length,
        separatorBuilder: (context, i) => const SizedBox(width: 12),
        itemBuilder: (context, i) => SizedBox(
          width: 190,
          child: FadeSlideIn(
            delay: Duration(milliseconds: 80 * i),
            child: tiles[i],
          ),
        ),
      ),
    );
  }

  /// A tile for one parameter (water level, rainfall, ...).
  Widget _metricTile(RtdasSeries s) {
    final p = s.param;
    final latest = s.latest.value;
    final d = p.decimals;
    final spark = [
      for (final pt in thinOut(s.within(RtdasRange.d7), 48,
          keepPeaks: RtdasParam.isRainKey(p.key)))
        pt.value,
    ];

    String? note;
    IconData? noteIcon;
    Color? noteColor;

    if (RtdasParam.isRainKey(p.key)) {
      final isHourly = p.key.toLowerCase().contains('hour');
      if (isHourly) {
        note = _texts.last24hTotal
            .replaceFirst('{value}',
                s.sumOver(const Duration(hours: 24)).toStringAsFixed(d))
            .replaceFirst('{unit}', p.unit);
      } else {
        note = _texts.peakLabel
            .replaceFirst('{value}', s.max.toStringAsFixed(d))
            .replaceFirst('{unit}', p.unit);
      }
    } else {
      final change = s.changeOver(const Duration(hours: 24));
      if (change == null) {
        note = _texts.rangeNote
            .replaceFirst('{min}', s.min.toStringAsFixed(d))
            .replaceFirst('{max}', s.max.toStringAsFixed(d));
      } else {
        final up = change > 0;
        final flat = change.abs() < 1e-9;
        note = _texts.changeIn24h
            .replaceFirst('{value}', change.abs().toStringAsFixed(d))
            .replaceFirst('{unit}', p.unit);
        noteIcon = flat
            ? Icons.remove_rounded
            : (up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded);
        noteColor = flat
            ? AppColors.brandInkSoft
            : (up ? AppColors.brandBlue : AppColors.brandTeal);
      }
    }

    return StationMetricTile(
      label: p.label,
      icon: _iconFor(p.key),
      color: p.color,
      value: latest,
      decimals: d,
      unit: p.unit,
      // Levels roll only a little (a level counting up from 0 means nothing).
      rollFrom: RtdasParam.isRainKey(p.key) ? 0 : latest - latest.abs() * 0.02,
      note: note,
      noteIcon: noteIcon,
      noteColor: noteColor,
      spark: spark,
    );
  }

  /// A tile that sums up the gates: how many are open and the total opening.
  Widget _gatesTile(RtdasStationReadings r) {
    final total = r.gateTotal!;
    final open = r.openGateCount;
    final spark = [
      for (final pt in thinOut(total.within(RtdasRange.d7), 48)) pt.value,
    ];
    return StationMetricTile(
      label: _texts.gatesTileLabel,
      icon: Icons.sensor_door_rounded,
      color: AppColors.brandBlue,
      value: open.toDouble(),
      decimals: 0,
      unit: _texts.gatesTileOf.replaceFirst('{total}', '${r.gates.length}'),
      note: open == 0
          ? _texts.gatesAllClosed
          : _texts.gatesTotalOpening
              .replaceFirst('{value}', total.latest.value.toStringAsFixed(2)),
      spark: spark,
    );
  }

  IconData _iconFor(String key) {
    final k = key.toLowerCase();
    if (k.contains('rain')) return Icons.water_drop_rounded;
    if (k.contains('level')) return Icons.water_rounded;
    if (k.contains('temp')) return Icons.thermostat_rounded;
    if (k.contains('humid')) return Icons.opacity_rounded;
    if (k.contains('wind')) return Icons.air_rounded;
    if (k.contains('volt') || k.contains('battery')) {
      return Icons.battery_charging_full_rounded;
    }
    return Icons.sensors_rounded;
  }

  // ---------------------------------------------------------------------------
  // Trends
  // ---------------------------------------------------------------------------

  Widget _trends(RtdasStationReadings r) {
    final ids = _chipIds(r);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _rangeRow(),
        const SizedBox(height: 10),
        _paramRow(r, ids),
        const SizedBox(height: 14),
        Container(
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
          child: _chart(r),
        ),
      ],
    );
  }

  Widget _rangeRow() {
    final labels = {
      RtdasRange.h24: _texts.range24h,
      RtdasRange.d7: _texts.range7d,
      RtdasRange.d30: _texts.range30d,
      RtdasRange.all: _texts.rangeAll,
    };
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(vertical: 4),
        children: [
          for (final entry in labels.entries) ...[
            BrandFilterChip(
              label: entry.value,
              selected: _range == entry.key,
              onTap: () => setState(() => _range = entry.key),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _paramRow(RtdasStationReadings r, List<String> ids) {
    if (ids.length < 2) return const SizedBox.shrink(); // nothing to choose
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(vertical: 4),
        children: [
          for (final id in ids) ...[
            BrandFilterChip(
              label: _chipLabel(r, id),
              dotColor: _chipColor(r, id),
              accent: _chipColor(r, id),
              selected: _selected.contains(id),
              onTap: () => _toggleChip(id),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  String _chipLabel(RtdasStationReadings r, String id) {
    if (id == _gatesChip) return 'Gates';
    return r.series.firstWhere((s) => s.param.key == id).param.label;
  }

  Color _chipColor(RtdasStationReadings r, String id) {
    if (id == _gatesChip) return AppColors.brandBlue;
    return r.series.firstWhere((s) => s.param.key == id).param.color;
  }

  Widget _chart(RtdasStationReadings r) {
    final lines = <ChartSeries>[];
    var unit = '';

    for (final id in _chipIds(r)) {
      if (!_selected.contains(id)) continue;

      if (id == _gatesChip) {
        final gates = r.activeGates;
        for (var i = 0; i < gates.length; i++) {
          final g = gates[i];
          lines.add(ChartSeries(
            label: g.param.label,
            color: _gatePalette[i % _gatePalette.length],
            unit: 'm',
            points: _chartPoints(g, false),
          ));
        }
        if (unit.isEmpty) unit = 'm';
      } else {
        final s = r.series.firstWhere((s) => s.param.key == id);
        lines.add(ChartSeries(
          label: s.param.label,
          color: s.param.color,
          unit: s.param.unit,
          filled: lines.isEmpty,
          points: _chartPoints(s, RtdasParam.isRainKey(id)),
        ));
        if (unit.isEmpty) unit = s.param.unit;
      }
    }

    // Rainfall and gate openings can never be negative: start those at zero.
    final fromZero = _selected
        .every((id) => id == _gatesChip || RtdasParam.isRainKey(id));

    return TimeSeriesChart(
      series: lines,
      yUnit: unit,
      height: 250,
      zeroBased: fromZero,
    );
  }

  /// The points of [s] inside the chosen range, thinned out for drawing.
  List<ChartPoint> _chartPoints(RtdasSeries s, bool keepPeaks) {
    return [
      for (final p in thinOut(s.within(_range), 220, keepPeaks: keepPeaks))
        ChartPoint(p.time, p.value),
    ];
  }

  // ---------------------------------------------------------------------------
  // Station information
  // ---------------------------------------------------------------------------

  Widget _infoCard(RtdasStationReadings r) {
    final hasLocation = widget.lat != 0 || widget.lng != 0;
    final coverage = r.firstTime == null || r.lastTime == null
        ? null
        : _texts.coverageFormat
            .replaceFirst('{n}', '${r.readingCount}')
            .replaceFirst('{from}', shortDate(r.firstTime!))
            .replaceFirst('{to}', shortDate(r.lastTime!));

    return SettingsCard(
      children: [
        SettingsRow(
          icon: Icons.badge_outlined,
          title: _texts.stationIdLabel,
          subtitle: widget.stationId,
          valueRow: true,
        ),
        SettingsRow(
          icon: Icons.category_rounded,
          iconColor: AppColors.brandTeal,
          title: _texts.typeLabel,
          subtitle: widget.stationType.isEmpty ? '—' : widget.stationType,
          valueRow: true,
        ),
        if (widget.project.isNotEmpty)
          SettingsRow(
            icon: Icons.account_tree_outlined,
            iconColor: const Color(0xFF6366F1),
            title: _texts.projectLabel,
            subtitle: widget.project,
            valueRow: true,
          ),
        if (hasLocation)
          SettingsRow(
            icon: Icons.location_on_outlined,
            iconColor: const Color(0xFFE07E2F),
            title: _texts.coordinatesLabel,
            subtitle:
                '${widget.lat.toStringAsFixed(5)}, ${widget.lng.toStringAsFixed(5)}',
            valueRow: true,
          ),
        if (coverage != null)
          SettingsRow(
            icon: Icons.timeline_rounded,
            title: _texts.coverageLabel,
            subtitle: coverage,
            valueRow: true,
          ),
      ],
    );
  }
}
