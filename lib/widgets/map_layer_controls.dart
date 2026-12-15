import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../core/theme/app_colors.dart';

/// The small control line under a layer that is on, in the Map Layers panel:
/// a "show names" button (only for layers that have names), a "zoom to layer"
/// button, and an opacity slider. Same tools as the web portal's layer list.
class MapLayerControls extends StatelessWidget {
  final MapLayerConfig layer;
  final LayersTexts texts;
  final double opacity; // 0..1
  final ValueChanged<double> onOpacityChanged;
  final bool labelsOn;
  final ValueChanged<bool> onLabelsChanged;
  final VoidCallback onZoomTo;

  const MapLayerControls({
    super.key,
    required this.layer,
    required this.texts,
    required this.opacity,
    required this.onOpacityChanged,
    required this.labelsOn,
    required this.onLabelsChanged,
    required this.onZoomTo,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Lines up with the layer name (past the colour swatch).
      padding: const EdgeInsets.only(left: 28, top: 2),
      child: Row(
        children: [
          if (layer.showLabels)
            _iconButton(
              icon: labelsOn ? Icons.label_rounded : Icons.label_off_outlined,
              tooltip: texts.showNames,
              active: labelsOn,
              onTap: () => onLabelsChanged(!labelsOn),
            ),
          _iconButton(
            icon: Icons.zoom_in_map_rounded,
            tooltip: texts.zoomToLayer,
            active: false,
            onTap: onZoomTo,
          ),
          const Icon(
            Icons.opacity_rounded,
            size: 16,
            color: AppColors.textMuted,
          ),
          Expanded(child: _opacitySlider(context)),
          SizedBox(
            width: 36,
            child: Text(
              '${(opacity * 100).round()}%',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _opacitySlider(BuildContext context) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.border,
        thumbColor: AppColors.primary,
      ),
      child: Slider(
        value: opacity,
        min: 0.1, // never fully invisible: turn the layer off for that
        max: 1,
        semanticFormatterCallback: (v) =>
            '${texts.opacityLabel} ${(v * 100).round()}%',
        onChanged: onOpacityChanged,
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    required bool active,
    required VoidCallback onTap,
  }) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 18),
      color: active ? AppColors.primary : AppColors.textSecondary,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
    );
  }
}
