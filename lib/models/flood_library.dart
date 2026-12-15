/// One discharge of the flood library and the water level it gives at each
/// gauge (by the gauge's key).
class FloodFlow {
  final double discharge; // m³/s at CWC Nasik
  final Map<String, double> levels; // gauge key -> water level in m

  const FloodFlow(this.discharge, this.levels);

  /// The discharge as the tile address writes it: "850", or "12.5".
  String get dischargeText {
    final whole = discharge.roundToDouble() == discharge;
    return whole ? discharge.toInt().toString() : discharge.toString();
  }
}

/// A gauge whose water level the library gives, e.g. "Holkar Bridge".
class FloodGauge {
  final String key; // e.g. 'holkarBridge'
  final String name; // e.g. 'Holkar Bridge'

  const FloodGauge(this.key, this.name);
}

/// The flood extent library: flood pictures made ahead of time for a list
/// of steady discharges from Gangapur Dam.
///
/// Backend shape (GET /flood/library):
/// `{ data: { flows: [{q, levels:{key: m}}], gauges: [{key, name}], ... } }`
class FloodLibrary {
  final List<FloodFlow> flows; // smallest discharge first
  final List<FloodGauge> gauges;

  const FloodLibrary({required this.flows, required this.gauges});

  /// Reads the backend answer. Returns null if it has no discharges.
  static FloodLibrary? fromJson(dynamic json) {
    final data = json is Map ? json['data'] : null;
    if (data is! Map || data['flows'] is! List) return null;

    final flows = <FloodFlow>[];
    for (final f in data['flows'] as List) {
      if (f is! Map) continue;
      final q = _asDouble(f['q']);
      if (q == null) continue;
      final levels = <String, double>{};
      final raw = f['levels'];
      if (raw is Map) {
        raw.forEach((key, value) {
          final level = _asDouble(value);
          if (level != null) levels['$key'] = level;
        });
      }
      flows.add(FloodFlow(q, levels));
    }
    if (flows.isEmpty) return null;
    flows.sort((a, b) => a.discharge.compareTo(b.discharge));

    final gauges = <FloodGauge>[];
    final rawGauges = data['gauges'];
    if (rawGauges is List) {
      for (final g in rawGauges) {
        if (g is Map && g['key'] != null) {
          gauges.add(FloodGauge('${g['key']}', '${g['name'] ?? g['key']}'));
        }
      }
    }
    return FloodLibrary(flows: flows, gauges: gauges);
  }

  /// The position of [discharge] in [flows], or the middle when missing.
  int indexOf(double discharge) {
    final i = flows.indexWhere((f) => f.discharge == discharge);
    return i >= 0 ? i : flows.length ~/ 2;
  }

  static double? _asDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v');
  }
}
