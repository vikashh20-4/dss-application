import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../models/geo_point.dart';

/// Writes each point's name in a small white box to the right of its marker.
///
/// Put it inside `FlutterMap(children: [...])`, after the marker layer. It
/// redraws whenever the map moves. A label that would cover a marker or an
/// earlier label is left out (the web portal does the same), so the map never
/// turns into a pile of text. Zoom in and the hidden labels appear.
class MapPointLabels extends StatelessWidget {
  final List<GeoPoint> points;

  /// Half the marker width: the label starts just after the marker.
  final double markerRadius;

  const MapPointLabels({
    super.key,
    required this.points,
    this.markerRadius = 15,
  });

  static const _textStyle = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const _padding = EdgeInsets.symmetric(horizontal: 6, vertical: 2);

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    // Labels must not cover any marker, so start with every marker's box.
    final placed = <Rect>[
      for (final p in points)
        Rect.fromCircle(
          center: camera.latLngToScreenOffset(LatLng(p.lat, p.lng)),
          radius: markerRadius,
        ),
    ];
    final labels = <Widget>[];

    for (final p in points) {
      if (p.name.trim().isEmpty) continue;
      final centre = camera.latLngToScreenOffset(LatLng(p.lat, p.lng));
      final box = _labelBox(p.name, centre);
      // Skip this label if it would cover a marker or a label already shown.
      if (placed.any((other) => other.overlaps(box))) continue;
      placed.add(box);
      labels.add(
        Positioned(
          left: box.left,
          top: box.top,
          child: IgnorePointer(child: _label(p.name)),
        ),
      );
    }

    return Stack(children: labels);
  }

  /// Where the label for [name] goes on screen, next to the marker at [centre].
  Rect _labelBox(String name, Offset centre) {
    final text = TextPainter(
      text: TextSpan(text: name, style: _textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = text.width + _padding.horizontal + 2; // + border
    final height = text.height + _padding.vertical + 2;
    return Rect.fromLTWH(
      centre.dx + markerRadius + 2,
      centre.dy - height / 2,
      width,
      height,
    );
  }

  /// The white name box itself.
  Widget _label(String name) {
    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Text(name, style: _textStyle, maxLines: 1),
    );
  }
}
