/// The ground along a line drawn on the map: for each sample, how far along
/// the line it is (metres) and how high the ground is there (metres).
class TerrainProfile {
  final List<double> distances; // metres from the start of the line
  final List<double?> elevations; // metres; null where there is no data
  final String source; // which elevation model the backend used

  const TerrainProfile({
    required this.distances,
    required this.elevations,
    this.source = '',
  });

  /// Total length of the line, in metres.
  double get length => distances.isEmpty ? 0 : distances.last;

  /// Only the samples that have a height.
  List<double> get knownElevations => elevations.whereType<double>().toList();

  /// Reads the backend answer:
  /// `{"distance": [...], "elevation": [...], "source": "..."}`.
  /// Returns null when the answer does not look like a profile.
  static TerrainProfile? fromJson(dynamic json) {
    if (json is! Map) return null;
    final rawDistances = json['distance'];
    final rawElevations = json['elevation'];
    if (rawDistances is! List || rawElevations is! List) return null;
    if (rawDistances.length != rawElevations.length) return null;
    final profile = TerrainProfile(
      distances: [for (final d in rawDistances) (d as num?)?.toDouble() ?? 0],
      elevations: [for (final e in rawElevations) (e as num?)?.toDouble()],
      source: '${json['source'] ?? ''}',
    );
    return profile.knownElevations.isEmpty ? null : profile;
  }
}
