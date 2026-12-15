import 'dart:math' as math;

// Some GeoJSON files are saved in UTM metres (e.g. EPSG:32643, "WGS 84 /
// UTM zone 43N") instead of longitude / latitude. The map needs degrees, so
// such a file is converted once, right after it is downloaded.

/// The UTM zone of a GeoJSON file's "crs" (32601..32660 = zones 1..60
/// north). Null when the file is already in degrees, or unknown.
int? utmZoneOf(dynamic geojson) {
  if (geojson is! Map) return null;
  final crs = geojson['crs'];
  if (crs is! Map || crs['properties'] is! Map) return null;
  final name = '${(crs['properties'] as Map)['name'] ?? ''}';
  final match = RegExp(r'EPSG::?326(\d\d)$').firstMatch(name);
  if (match == null) return null;
  return int.parse(match.group(1)!);
}

/// Rewrites every coordinate of a UTM GeoJSON file into [longitude,
/// latitude] degrees. A file in degrees is returned as it is.
dynamic geoJsonInDegrees(dynamic geojson) {
  final zone = utmZoneOf(geojson);
  if (zone == null) return geojson;
  final copy = Map<String, dynamic>.from(geojson as Map);
  copy.remove('crs');
  final features = copy['features'];
  if (features is List) {
    copy['features'] = [for (final f in features) _featureInDegrees(f, zone)];
  }
  return copy;
}

dynamic _featureInDegrees(dynamic feature, int zone) {
  if (feature is! Map || feature['geometry'] is! Map) return feature;
  final geometry = Map<String, dynamic>.from(feature['geometry'] as Map);
  geometry['coordinates'] = _convert(geometry['coordinates'], zone);
  return {...feature, 'geometry': geometry};
}

/// Walks the nested coordinate lists; a list of 2+ numbers is one position.
dynamic _convert(dynamic coords, int zone) {
  if (coords is! List || coords.isEmpty) return coords;
  if (coords.first is num) {
    if (coords.length < 2) return coords;
    final position = utmToLngLat(
      (coords[0] as num).toDouble(),
      (coords[1] as num).toDouble(),
      zone,
    );
    return position;
  }
  return [for (final c in coords) _convert(c, zone)];
}

/// One UTM point (northern hemisphere) to [longitude, latitude] in degrees,
/// with the standard series formulas (accurate to well under a metre).
List<double> utmToLngLat(double easting, double northing, int zone) {
  const a = 6378137.0; // WGS 84 Earth radius at the equator
  const f = 1 / 298.257223563; // WGS 84 flattening
  const k0 = 0.9996; // UTM scale on the central meridian
  final e2 = f * (2 - f);
  final ep2 = e2 / (1 - e2);
  final e1 = (1 - math.sqrt(1 - e2)) / (1 + math.sqrt(1 - e2));

  final x = easting - 500000; // remove the false easting
  final m = northing / k0;
  final mu = m / (a * (1 - e2 / 4 - 3 * e2 * e2 / 64 - 5 * e2 * e2 * e2 / 256));
  // The "footprint latitude".
  final phi1 =
      mu +
      (3 * e1 / 2 - 27 * math.pow(e1, 3) / 32) * math.sin(2 * mu) +
      (21 * e1 * e1 / 16 - 55 * math.pow(e1, 4) / 32) * math.sin(4 * mu) +
      (151 * math.pow(e1, 3) / 96) * math.sin(6 * mu) +
      (1097 * math.pow(e1, 4) / 512) * math.sin(8 * mu);

  final sin1 = math.sin(phi1);
  final cos1 = math.cos(phi1);
  final tan1 = math.tan(phi1);
  final n1 = a / math.sqrt(1 - e2 * sin1 * sin1);
  final t1 = tan1 * tan1;
  final c1 = ep2 * cos1 * cos1;
  final r1 = a * (1 - e2) / math.pow(1 - e2 * sin1 * sin1, 1.5);
  final d = x / (n1 * k0);

  final lat =
      phi1 -
      (n1 * tan1 / r1) *
          (d * d / 2 -
              (5 + 3 * t1 + 10 * c1 - 4 * c1 * c1 - 9 * ep2) *
                  math.pow(d, 4) /
                  24 +
              (61 +
                      90 * t1 +
                      298 * c1 +
                      45 * t1 * t1 -
                      252 * ep2 -
                      3 * c1 * c1) *
                  math.pow(d, 6) /
                  720);
  final lng =
      (d -
          (1 + 2 * t1 + c1) * math.pow(d, 3) / 6 +
          (5 - 2 * c1 + 28 * t1 - 3 * c1 * c1 + 8 * ep2 + 24 * t1 * t1) *
              math.pow(d, 5) /
              120) /
      cos1;
  final centralMeridian = (zone - 1) * 6 - 180 + 3;
  return [centralMeridian + lng * 180 / math.pi, lat * 180 / math.pi];
}
