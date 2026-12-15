/// One gate of a dam and how far it is open, in metres.
class GateOpening {
  final String name; // e.g. "G2", or "S1·G2" when a dam has two gate stations
  final double metres;

  const GateOpening(this.name, this.metres);

  bool get isOpen => metres > 0;
}

/// The newest RTDAS reading shown on a point's card on the map: one main
/// value (usually the water level) and, for a dam, its gate openings.
class LiveReading {
  final String valueKey; // the data column, e.g. 'water_level'
  final double? value; // null when the station sent no number
  final DateTime? time; // when the reading was taken
  final int totalGates; // 0 for a station without gates
  final List<GateOpening> gates; // the gates that sent a reading

  const LiveReading({
    required this.valueKey,
    required this.value,
    required this.time,
    this.totalGates = 0,
    this.gates = const [],
  });

  /// True when nothing useful came back at all.
  bool get isEmpty => value == null && gates.isEmpty;

  /// The gates that are open right now.
  List<GateOpening> get openGates => gates.where((g) => g.isOpen).toList();
}
