import 'package:flutter/material.dart';
import 'rtdas_data.dart';

/// One clean reading: when, and how much.
class RtdasPoint {
  final DateTime time;
  final double value;

  const RtdasPoint(this.time, this.value);
}

/// How far back the charts and the summary look.
enum RtdasRange { h24, d7, d30, all }

/// All the readings of ONE parameter (e.g. water level), oldest first, with
/// the numbers the detail screen needs (latest, min / max / average, changes).
class RtdasSeries {
  final RtdasParam param;
  final List<RtdasPoint> points; // oldest first, never empty

  const RtdasSeries(this.param, this.points);

  RtdasPoint get latest => points.last;

  /// The readings inside [range], counted back from the newest reading (not
  /// from "now", so a station that stopped reporting still shows its data).
  List<RtdasPoint> within(RtdasRange range) {
    final window = _window(range);
    if (window == null) return points;
    final from = latest.time.subtract(window);
    return [
      for (final p in points)
        if (!p.time.isBefore(from)) p,
    ];
  }

  double get min => _min(points);
  double get max => _max(points);

  static Duration? _window(RtdasRange range) {
    switch (range) {
      case RtdasRange.h24:
        return const Duration(hours: 24);
      case RtdasRange.d7:
        return const Duration(days: 7);
      case RtdasRange.d30:
        return const Duration(days: 30);
      case RtdasRange.all:
        return null;
    }
  }

  /// How much the value changed over the last [span] (latest minus the reading
  /// from about [span] ago). Null when there is not that much history.
  double? changeOver(Duration span) {
    final target = latest.time.subtract(span);
    RtdasPoint? before;
    for (final p in points) {
      if (p.time.isAfter(target)) break;
      before = p;
    }
    if (before == null) return null;
    return latest.value - before.value;
  }

  /// The sum of all readings over the last [span] (used for hourly rainfall).
  double sumOver(Duration span) {
    final from = latest.time.subtract(span);
    var total = 0.0;
    for (final p in points) {
      if (p.time.isAfter(from)) total += p.value;
    }
    return total;
  }
}

double _min(List<RtdasPoint> pts) {
  var m = pts.first.value;
  for (final p in pts) {
    if (p.value < m) m = p.value;
  }
  return m;
}

double _max(List<RtdasPoint> pts) {
  var m = pts.first.value;
  for (final p in pts) {
    if (p.value > m) m = p.value;
  }
  return m;
}

/// The average of the readings in [pts].
double averageOf(List<RtdasPoint> pts) {
  if (pts.isEmpty) return 0;
  var total = 0.0;
  for (final p in pts) {
    total += p.value;
  }
  return total / pts.length;
}

/// Min and max of [pts] (the list must not be empty).
double minOf(List<RtdasPoint> pts) => _min(pts);
double maxOf(List<RtdasPoint> pts) => _max(pts);

/// Everything the detail screen shows, worked out once from the raw rows.
class RtdasStationReadings {
  /// The non-gate parameters (water level, rainfall, ...), in column order.
  final List<RtdasSeries> series;

  /// The gate openings (gate_1 ... gate_N), in order.
  final List<RtdasSeries> gates;

  /// The total opening of all gates over time (sum of the gates per reading),
  /// or null when the station has no gates.
  final RtdasSeries? gateTotal;

  final int readingCount;
  final DateTime? firstTime;
  final DateTime? lastTime;

  const RtdasStationReadings({
    required this.series,
    required this.gates,
    required this.gateTotal,
    required this.readingCount,
    required this.firstTime,
    required this.lastTime,
  });

  bool get isEmpty => series.isEmpty && gates.isEmpty;

  /// The gates that have ever been open (the always-closed ones are noise).
  List<RtdasSeries> get activeGates => [
        for (final g in gates)
          if (g.max > 0) g,
      ];

  /// How many gates are open at the latest reading.
  int get openGateCount => [
        for (final g in gates)
          if (g.latest.value > 0) g,
      ].length;

  /// Builds the readings from the backend response.
  factory RtdasStationReadings.from(RtdasData data) {
    final timeCol = data.resolveTimeColumn();

    // Parse the reading times once, oldest first.
    final timed = <MapEntry<DateTime, Map<String, dynamic>>>[];
    for (final row in data.rows) {
      final t = DateTime.tryParse('${row[timeCol]}');
      if (t != null) timed.add(MapEntry(t.toLocal(), row));
    }
    timed.sort((a, b) => a.key.compareTo(b.key));

    final series = <RtdasSeries>[];
    final gates = <RtdasSeries>[];
    var colorIndex = 0;

    for (final key in data.parameterColumns()) {
      final points = <RtdasPoint>[];
      for (final entry in timed) {
        final v = rtdasReading(entry.value[key]);
        if (v != null) points.add(RtdasPoint(entry.key, v));
      }
      if (points.isEmpty) continue;
      final param = RtdasParam.of(key, colorIndex++);
      if (RtdasParam.isGateKey(key)) {
        gates.add(RtdasSeries(param, points));
      } else {
        series.add(RtdasSeries(param, points));
      }
    }

    // Total gate opening per reading time.
    RtdasSeries? gateTotal;
    if (gates.isNotEmpty) {
      final totals = <DateTime, double>{};
      for (final g in gates) {
        for (final p in g.points) {
          totals[p.time] = (totals[p.time] ?? 0) + p.value;
        }
      }
      final times = totals.keys.toList()..sort();
      gateTotal = RtdasSeries(
        const RtdasParam(
          key: 'gate_total',
          label: 'Total gate opening',
          unit: 'm',
          color: Color(0xFF0EA5E9),
        ),
        [for (final t in times) RtdasPoint(t, totals[t]!)],
      );
    }

    return RtdasStationReadings(
      series: series,
      gates: gates,
      gateTotal: gateTotal,
      readingCount: timed.length,
      firstTime: timed.isEmpty ? null : timed.first.key,
      lastTime: timed.isEmpty ? null : timed.last.key,
    );
  }
}

/// Thins [points] down to about [maxPoints] so a long history draws fast.
/// With [keepPeaks] each stretch keeps its highest reading (so a rainfall spike
/// is never lost); otherwise it keeps the last reading of each stretch.
List<RtdasPoint> thinOut(List<RtdasPoint> points, int maxPoints,
    {bool keepPeaks = false}) {
  if (points.length <= maxPoints) return points;
  final step = (points.length / maxPoints).ceil();
  final result = <RtdasPoint>[];
  for (var start = 0; start < points.length; start += step) {
    final end = (start + step).clamp(0, points.length);
    final bucket = points.sublist(start, end);
    if (keepPeaks) {
      var best = bucket.first;
      for (final p in bucket) {
        if (p.value > best.value) best = p;
      }
      result.add(best);
    } else {
      result.add(bucket.last);
    }
  }
  return result;
}
