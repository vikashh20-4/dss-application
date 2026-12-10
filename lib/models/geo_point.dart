/// A single map point parsed from a GeoJSON feature (station, forecast
/// location, dam, etc.). Carries where it is, its name, and the raw feature
/// properties so a detail screen can read station id / type / river / etc.
class GeoPoint {
  final double lat;
  final double lng;
  final String name;
  final Map<String, dynamic> props;

  const GeoPoint({
    required this.lat,
    required this.lng,
    required this.name,
    this.props = const {},
  });

  /// Builds a point from one GeoJSON Feature. Returns null if it has no
  /// usable Point geometry.
  static GeoPoint? fromFeature(Map<String, dynamic> feature) {
    final geometry = feature['geometry'];
    if (geometry is! Map) return null;
    if (geometry['type'] != 'Point') return null;
    final coords = geometry['coordinates'];
    if (coords is! List || coords.length < 2) return null;
    final lng = _toDouble(coords[0]);
    final lat = _toDouble(coords[1]);
    if (lng == null || lat == null) return null;

    final rawProps = feature['properties'];
    final props = rawProps is Map
        ? Map<String, dynamic>.from(rawProps)
        : <String, dynamic>{};

    final name = (_pick(props, const [
          'name',
          'Name',
          'station_name',
          'Station',
          'label',
          'Label',
        ]) ??
            '')
        .toString();

    return GeoPoint(lat: lat, lng: lng, name: name, props: props);
  }

  /// The station id used by the RTDAS endpoints.
  String get stationId =>
      (_pick(props, const ['station_id', 'id', 'station_code', 'rtdas_id']) ??
              '')
          .toString();

  /// The station type (e.g. 'ARS', 'AWLG-RIVER') used by RTDAS endpoints.
  String get stationType =>
      (_pick(props, const ['station_type', 'type', 'normalized_type']) ?? '')
          .toString();

  static dynamic _pick(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v != null && v.toString().isNotEmpty) return v;
    }
    return null;
  }

  static double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value');
  }
}
