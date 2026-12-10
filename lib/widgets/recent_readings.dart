import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/time_format.dart';
import '../models/rtdas_data.dart';
import '../models/rtdas_series.dart';

/// The newest readings of a station, newest first, as a clean list.
///
/// The time column stays fixed on the left. The value columns share the rest of
/// the width; if there are too many to fit (a weather station has six) they
/// scroll sideways while the time stays put. Rainfall shows in colour only when
/// it actually rained, levels show a small arrow for rising or falling, and the
/// newest row is highlighted. "Show more" reveals older readings.
class RecentReadings extends StatefulWidget {
  final RtdasStationReadings readings;
  final StationDetailTexts texts;

  const RecentReadings({
    super.key,
    required this.readings,
    required this.texts,
  });

  @override
  State<RecentReadings> createState() => _RecentReadingsState();
}

/// One column of values (a parameter, or the count of open gates).
class _Column {
  final String label;
  final String unit;
  final Color color;
  final int decimals;
  final bool isRain;
  final bool isGateCount;
  final Map<DateTime, double> values;

  const _Column({
    required this.label,
    required this.unit,
    required this.color,
    required this.decimals,
    required this.isRain,
    required this.isGateCount,
    required this.values,
  });
}

class _RecentReadingsState extends State<RecentReadings> {
  static const int _collapsedRows = 8;
  static const int _expandedRows = 24;
  static const double _timeWidth = 92;
  static const double _minColumn = 76; // three columns fit on a phone
  static const double _scrollColumn = 96; // width when columns must scroll
  static const double _headerHeight = 54;
  static const double _rowHeight = 56;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.readings;
    final texts = widget.texts;

    // Every column: each parameter, then the open-gate count.
    final columns = <_Column>[
      for (final s in r.series)
        _Column(
          label: s.param.label,
          unit: s.param.unit,
          color: s.param.color,
          decimals: s.param.decimals,
          isRain: RtdasParam.isRainKey(s.param.key),
          isGateCount: false,
          values: {for (final p in s.points) p.time: p.value},
        ),
      if (r.gates.isNotEmpty)
        _Column(
          label: texts.gatesColumn,
          unit: '',
          color: AppColors.brandBlue,
          decimals: 0,
          isRain: false,
          isGateCount: true,
          values: _openGateCounts(r),
        ),
    ];

    // The times to show, newest first.
    final times = <DateTime>{
      for (final s in r.series) for (final p in s.points) p.time,
      for (final g in r.gates) for (final p in g.points) p.time,
    }.toList()
      ..sort((a, b) => b.compareTo(a));
    final limit = _expanded ? _expandedRows : _collapsedRows;
    final shown = times.take(limit).toList();
    final canExpand = times.length > _collapsedRows;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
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
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _grid(columns, shown, texts),
          ),
          if (canExpand) _toggle(texts),
        ],
      ),
    );
  }

  /// How many gates are open at each reading time.
  Map<DateTime, double> _openGateCounts(RtdasStationReadings r) {
    final counts = <DateTime, double>{};
    for (final g in r.gates) {
      for (final p in g.points) {
        counts[p.time] = (counts[p.time] ?? 0) + (p.value > 0 ? 1 : 0);
      }
    }
    return counts;
  }

  // --- The grid --------------------------------------------------------------

  Widget _grid(List<_Column> columns, List<DateTime> times, StationDetailTexts texts) {
    return LayoutBuilder(
      builder: (context, c) {
        final available = c.maxWidth - _timeWidth;
        // If the columns fit side by side, share the width. If not, give each
        // a comfortable width and let them scroll next to the fixed time.
        final fitWidth = available / columns.length;
        final fits = fitWidth >= _minColumn;
        final columnWidth = fits ? fitWidth : _scrollColumn;
        final valuesWidth = columnWidth * columns.length;
        final scrolls = !fits;

        // The right-hand part: the header and one row per reading.
        final values = SizedBox(
          width: valuesWidth,
          child: Column(
            children: [
              _valueHeader(columns, columnWidth),
              for (var i = 0; i < times.length; i++)
                _valueRow(columns, times, i, columnWidth),
            ],
          ),
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The time column never scrolls.
            SizedBox(
              width: _timeWidth,
              child: Column(
                children: [
                  _timeHeader(texts.timeColumn),
                  for (var i = 0; i < times.length; i++)
                    _timeCell(times[i], i),
                ],
              ),
            ),
            Expanded(
              child: scrolls
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: values,
                    )
                  : values,
            ),
          ],
        );
      },
    );
  }

  Color _rowColor(int index) {
    if (index == 0) return AppColors.brandBlue.withValues(alpha: 0.07);
    return index.isOdd ? const Color(0xFFF7FAFC) : Colors.white;
  }

  Widget _timeHeader(String label) {
    return Container(
      height: _headerHeight,
      color: AppColors.brandCanvas,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 14),
      child: Text(label, style: _headStyle),
    );
  }

  Widget _valueHeader(List<_Column> columns, double width) {
    return Container(
      height: _headerHeight,
      color: AppColors.brandCanvas,
      child: Row(
        children: [
          for (final col in columns)
            SizedBox(
              width: width,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      col.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: _headStyle,
                    ),
                    if (col.unit.isNotEmpty)
                      Text(
                        col.unit,
                        style: _headStyle.copyWith(
                          fontWeight: FontWeight.w500,
                          fontSize: 10.5,
                          color: AppColors.brandInkSoft,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  TextStyle get _headStyle => AppTextStyles.label.copyWith(
        color: AppColors.brandInk,
        fontWeight: FontWeight.w700,
        fontSize: 11,
        height: 1.2,
        letterSpacing: 0,
      );

  Widget _timeCell(DateTime time, int index) {
    final latest = index == 0;
    return Container(
      height: _rowHeight,
      color: _rowColor(index),
      padding: const EdgeInsets.only(left: 14),
      child: Row(
        children: [
          // A thin blue bar (with the blue tint and time) marks the newest
          // reading.
          if (latest)
            Container(
              width: 3,
              height: 30,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: AppColors.brandBlue,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shortDate(time),
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.brandNavy,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  clockTime(time),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(
                    color: latest ? AppColors.brandBlue : AppColors.brandInkSoft,
                    fontWeight: latest ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 11.5,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _valueRow(
      List<_Column> columns, List<DateTime> times, int index, double width) {
    final time = times[index];
    final olderTime = index + 1 < times.length ? times[index + 1] : null;

    return Container(
      height: _rowHeight,
      color: _rowColor(index),
      child: Row(
        children: [
          for (final col in columns)
            SizedBox(
              width: width,
              child: _valueCell(
                col,
                col.values[time],
                olderTime == null ? null : col.values[olderTime],
              ),
            ),
        ],
      ),
    );
  }

  /// One value: coloured when it matters, with a rising / falling arrow for
  /// levels.
  Widget _valueCell(_Column col, double? value, double? older) {
    if (value == null) {
      return Center(
        child: Text('—',
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.brandInkSoft,
              fontSize: 14,
            )),
      );
    }

    final zero = value.abs() < 1e-9;
    Color color = AppColors.brandNavy;
    var weight = FontWeight.w600;
    if (col.isRain) {
      color = zero ? AppColors.brandInkSoft : col.color;
      weight = zero ? FontWeight.w500 : FontWeight.w700;
    } else if (col.isGateCount) {
      color = zero ? AppColors.brandInkSoft : AppColors.brandBlue;
      weight = zero ? FontWeight.w500 : FontWeight.w700;
    }

    // Rising / falling compared with the reading before it (not for rain,
    // gate counts, or readings with no earlier value).
    IconData? arrow;
    Color arrowColor = AppColors.brandInkSoft;
    if (!col.isRain && !col.isGateCount && older != null) {
      final diff = value - older;
      if (diff > 1e-9) {
        arrow = Icons.arrow_drop_up_rounded;
        arrowColor = AppColors.brandBlue;
      } else if (diff < -1e-9) {
        arrow = Icons.arrow_drop_down_rounded;
        arrowColor = AppColors.brandTeal;
      }
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value.toStringAsFixed(col.decimals),
          style: AppTextStyles.bodyLarge.copyWith(
            color: color,
            fontWeight: weight,
            fontSize: 14,
            letterSpacing: -0.1,
          ),
        ),
        if (arrow != null) Icon(arrow, size: 20, color: arrowColor),
      ],
    );
  }

  // --- Show more / less ------------------------------------------------------

  Widget _toggle(StationDetailTexts texts) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 50,
        width: double.infinity,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.brandCanvas)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _expanded ? texts.showLess : texts.showMore,
              style: AppTextStyles.label.copyWith(
                color: AppColors.brandBlue,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: _expanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 300),
              child: const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: AppColors.brandBlue),
            ),
          ],
        ),
      ),
    );
  }
}
