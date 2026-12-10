/// One monitoring station from the backend roster (`/rtdas-stations/`).
///
/// The backend returns GeoJSON, so each station is one "feature": its
/// coordinates are in `geometry`, and its details are in `properties`.
class Station {
  final String id;
  final String name;
  final String type; // e.g. 'ARS', 'AWLG-DAM'
  final String project; // e.g. 'Godavari'
  final double lat;
  final double lng;

  const Station({
    required this.id,
    required this.name,
    required this.type,
    required this.project,
    required this.lat,
    required this.lng,
  });

  /// Builds a Station from one GeoJSON feature.
  factory Station.fromFeature(Map<String, dynamic> feature) {
    final props = _asMap(feature['properties']);
    final geometry = _asMap(feature['geometry']);
    final coords = geometry['coordinates'];

    // GeoJSON order is [longitude, latitude]. Fall back to the lat/lon props.
    double lng = 0;
    double lat = 0;
    if (coords is List && coords.length >= 2) {
      lng = _toDouble(coords[0]);
      lat = _toDouble(coords[1]);
    } else {
      lat = _toDouble(props['lat'] ?? props['Latitude']);
      lng = _toDouble(props['lon'] ?? props['Longitude']);
    }

    return Station(
      id: '${props['station_id'] ?? props['id'] ?? ''}',
      name: '${props['name'] ?? props['Station'] ?? 'Station'}',
      type: '${props['type'] ?? props['station_type'] ?? ''}',
      project: '${props['project_name'] ?? ''}',
      lat: lat,
      lng: lng,
    );
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
