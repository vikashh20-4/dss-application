import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import 'station_badge.dart';

/// A small, collapsible legend for the map. It lists the layers that are
/// currently enabled, each with a color symbol — exactly like the DSS portal's
/// "Active Layers" legend. Driven entirely by the enabled layers, so it updates
/// as the user toggles layers on and off.
class MapLegend extends StatefulWidget {
  final List<MapLayerConfig> enabledLayers;

  /// For layers with one colour per area (e.g. river catchments): the name
  /// and colour of each area, keyed by layer id. Listed under the layer.
  final Map<String, List<LegendSwatch>> areaSwatches;

  const MapLegend({
    super.key,
    required this.enabledLayers,
    this.areaSwatches = const {},
  });

  @override
  State<MapLegend> createState() => _MapLegendState();
}

class _MapLegendState extends State<MapLegend> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final layers = widget.enabledLayers;
    if (layers.isEmpty) return const SizedBox.shrink();

    if (!_open) {
      // Icon-only button (with a small count badge) instead of a text pill.
      return Material(
        color: AppColors.surface,
        elevation: 2,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: () => setState(() => _open = true),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.legend_toggle,
                  size: 22,
                  color: AppColors.primary,
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      '${layers.length}',
                      style: AppTextStyles.label.copyWith(
                        color: Colors.white,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      width: 200,
      constraints: const BoxConstraints(maxHeight: 280),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
            child: Row(
              children: [
                Text(
                  'Active Layers',
                  style: AppTextStyles.label.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _open = false),
                  child: const Icon(
                    Icons.close,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: AppSpacing.sm,
              ),
              itemCount: layers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _row(layers[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(MapLayerConfig layer) {
    final swatches = widget.areaSwatches[layer.id] ?? const <LegendSwatch>[];
    final title = Row(
      children: [
        _symbol(layer),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            layer.title,
            style: AppTextStyles.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    if (swatches.isEmpty) return title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [title, for (final s in swatches) _swatchRow(s)],
    );
  }

  /// One area under its layer: a colour square and the area's name.
  Widget _swatchRow(LegendSwatch swatch) {
    return Padding(
      padding: const EdgeInsets.only(left: 22, top: 6),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: swatch.color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              swatch.name,
              style: AppTextStyles.label.copyWith(fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// A symbol that matches how the layer is drawn: a dot for points, a short
  /// line for rivers/lines, a bordered square for polygons/boundaries.
  Widget _symbol(MapLayerConfig layer) {
    switch (layer.kind) {
      case MapLayerKind.point:
        if (layer.markerStyle == PointMarkerStyle.stationBadge) {
          return const StationBadge(kind: StationKind.dam, size: 16);
        }
        return Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: layer.color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        );
      case MapLayerKind.line:
      case MapLayerKind.vectorTile:
        return Container(
          width: 16,
          height: (layer.strokeWidth.clamp(1.5, 6)).toDouble(),
          decoration: BoxDecoration(
            color: layer.color,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      case MapLayerKind.polygon:
      case MapLayerKind.rasterTile:
        return Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: layer.color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: layer.color, width: 1.5),
          ),
        );
    }
  }
}

/// One coloured area in the legend (e.g. "Godavari" in orange).
class LegendSwatch {
  final String name;
  final Color color;

  const LegendSwatch(this.name, this.color);
}
