import '../config/active_config.dart';
import '../config/app_config.dart';
import '../models/geo_point.dart';
import '../models/live_reading.dart';
import '../models/rtdas_data.dart';
import 'rtdas_service.dart';

/// Finds which RTDAS stations give the live reading for a map point.
///
/// - An RTDAS station point measures itself.
/// - A forecast point (dam / gauge) is linked by name in the config.
/// Returns null when the point has no live reading.
LiveReadingLink? liveLinkFor(MapLayerConfig layer, GeoPoint point) {
  if (layer.id.toLowerCase().contains('rtdas')) {
    if (point.stationId.isEmpty) return null;
    return LiveReadingLink(
      nameContains: '',
      level: RtdasStationRef(point.stationId, point.stationType),
    );
  }
  final name = point.name.toLowerCase();
  for (final link in activeConfig.liveReadingLinks) {
    if (name.contains(link.nameContains.toLowerCase())) return link;
  }
  return null;
}

/// Reads the newest value of the level station and of every gate station
/// (all at the same time), and puts them together into one [LiveReading].
/// Returns null when the main station could not be read.
Future<LiveReading?> fetchLiveReading(LiveReadingLink link) async {
  final results = await Future.wait([
    fetchRtdasLatest(link.level.id, link.level.type),
    for (final gate in link.gateStations) fetchRtdasLatest(gate.id, gate.type),
  ]);
  if (!results.first.ok) return null;

  final main = RtdasData.fromJson(results.first.data);
  final row = main.latestRow ?? const <String, dynamic>{};
  final valueKey = _mainValueKey(main, row);

  final gates = <GateOpening>[];
  for (var i = 1; i < results.length; i++) {
    if (!results[i].ok) continue;
    final gateRow = RtdasData.fromJson(results[i].data).latestRow;
    if (gateRow == null) continue;
    // A dam read by two gate stations names its gates "S1·G1", "S2·G1", ...
    final prefix = link.gateStations.length > 1 ? 'S$i·' : '';
    gates.addAll(_gatesOf(gateRow, prefix));
  }

  return LiveReading(
    valueKey: valueKey,
    value: valueKey.isEmpty ? null : rtdasReading(row[valueKey]),
    time: _readingTime(main, row),
    totalGates: link.gates,
    // Keep only as many gates as the dam has (the stations send 8 columns).
    gates: link.gates == 0 ? const [] : gates.take(link.gates).toList(),
  );
}

/// The column to show: the water level when there is one, otherwise the
/// first reading that is not a gate (for example the rainfall).
String _mainValueKey(RtdasData data, Map<String, dynamic> row) {
  if (row.containsKey('water_level')) return 'water_level';
  for (final key in data.parameterColumns()) {
    if (!RtdasParam.isGateKey(key)) return key;
  }
  return '';
}

/// The gate columns "gate_1" ... "gate_8" of one reading.
List<GateOpening> _gatesOf(Map<String, dynamic> row, String prefix) {
  final gates = <GateOpening>[];
  for (var n = 1; n <= 8; n++) {
    final metres = rtdasReading(row['gate_$n']);
    if (metres != null) gates.add(GateOpening('${prefix}G$n', metres));
  }
  return gates;
}

DateTime? _readingTime(RtdasData data, Map<String, dynamic> row) {
  final raw = row[data.resolveTimeColumn()] ?? row['created_at'];
  if (raw == null) return null;
  return DateTime.tryParse(raw.toString())?.toLocal();
}
