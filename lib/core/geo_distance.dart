import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

/// Length of a line on the map, in metres (along the Earth's surface).
double lineLengthMetres(List<LatLng> points) {
  const distance = Distance();
  var total = 0.0;
  for (var i = 1; i < points.length; i++) {
    total += distance.as(LengthUnit.Meter, points[i - 1], points[i]);
  }
  return total;
}

/// A distance in words people read easily: "850 m", "12.4 km".
String formatDistance(double metres, MapToolsTexts texts) {
  if (metres < 1000) return '${metres.round()} ${texts.metresUnit}';
  final km = metres / 1000;
  // Whole kilometres read best without decimals ("20 km", not "20.00 km").
  if ((km - km.round()).abs() < 0.005) {
    return '${km.round()} ${texts.kilometresUnit}';
  }
  final digits = km < 100 ? 2 : 1;
  return '${km.toStringAsFixed(digits)} ${texts.kilometresUnit}';
}
