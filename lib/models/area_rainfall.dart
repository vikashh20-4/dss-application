/// The rainfall forecast over one area (a basin or a catchment), worked out
/// by the backend from a weather model's grid.
///
/// The steps start at 08:30 IST (03:00 UTC), the start of the rain day,
/// like the web portal. Each step is the rain of one 3-hour interval.
class AreaRainfall {
  final double areaKm2; // the area's size, used for the water volume
  final List<RainStep> steps;

  const AreaRainfall({required this.areaKm2, required this.steps});

  /// Hours between two steps (3 for every model today).
  int get stepHours {
    if (steps.length < 2) return 3;
    final hours = steps[1].time.difference(steps[0].time).inHours;
    return hours > 0 ? hours : 3;
  }

  /// Total rain (mm) in the first [hours] hours.
  double rainForHours(int hours) {
    final count = (hours / stepHours).round().clamp(1, steps.length);
    var total = 0.0;
    for (final step in steps.take(count)) {
      total += step.rainMm;
    }
    return total;
  }

  /// Water volume (million cubic metres) of [rainMm] over the whole area.
  double volumeMcm(double rainMm) => areaKm2 * rainMm / 1000;

  /// Reads the backend's answer. [knownAreaKm2] (from the map file) wins
  /// over the backend's own measure, like the portal. Null = unreadable.
  static AreaRainfall? fromJson(dynamic json, {double? knownAreaKm2}) {
    if (json is! Map || json['hourly_timeseries'] is! List) return null;
    final all = <RainStep>[
      for (final row in json['hourly_timeseries'] as List)
        ?RainStep.fromJson(row),
    ];
    final backendArea = (json['area_km2'] as num?)?.toDouble() ?? 0;
    final area = (knownAreaKm2 != null && knownAreaKm2 > 0)
        ? knownAreaKm2
        : backendArea;
    return AreaRainfall(areaKm2: area, steps: _fromRainDayStart(all));
  }

  /// Drops the steps before the first one at 03:00 UTC (08:30 IST).
  static List<RainStep> _fromRainDayStart(List<RainStep> all) {
    final start = all.indexWhere(
      (s) => s.time.toUtc().hour == 3 && s.time.toUtc().minute == 0,
    );
    return start < 0 ? all : all.sublist(start);
  }
}

/// The rain of one forecast step.
class RainStep {
  final DateTime time; // when the step starts
  final double rainMm;

  const RainStep(this.time, this.rainMm);

  static RainStep? fromJson(dynamic row) {
    if (row is! Map) return null;
    final time = DateTime.tryParse('${row['time']}');
    if (time == null) return null;
    // The portal reads sum_mm first, then mean_mm.
    final rain = (row['sum_mm'] ?? row['mean_mm']) as num? ?? 0;
    return RainStep(time, rain.toDouble());
  }
}
