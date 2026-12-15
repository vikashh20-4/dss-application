import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../models/geo_point.dart';
import 'map_bottom_card.dart';
import 'station_badge.dart';

/// One point on the map together with the layer it belongs to.
class MapPointChoice {
  final MapLayerConfig layer;
  final GeoPoint point;

  const MapPointChoice(this.layer, this.point);
}

/// When several markers sit on the same spot, this card lists them so the
/// user can pick the one to open (the web portal does the same).
class MapPointChooser extends StatelessWidget {
  final List<MapPointChoice> choices;
  final PointPopupTexts texts;
  final ValueChanged<MapPointChoice> onPick;
  final VoidCallback onClose;

  const MapPointChooser({
    super.key,
    required this.choices,
    required this.texts,
    required this.onPick,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return MapBottomCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleRow(),
          // A long list scrolls instead of covering the whole map.
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              children: [for (final c in choices) _row(c)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _titleRow() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                texts.chooseTitle.replaceAll('{n}', '${choices.length}'),
                style: AppTextStyles.bodyLarge.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Text(texts.chooseHint, style: AppTextStyles.bodySmall),
            ],
          ),
        ),
        MapCardIconButton(
          icon: Icons.close_rounded,
          tooltip: texts.close,
          onPressed: onClose,
        ),
      ],
    );
  }

  Widget _row(MapPointChoice choice) {
    final name = choice.point.name.isEmpty
        ? choice.layer.title
        : choice.point.name;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => onPick(choice),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            _icon(choice),
            const SizedBox(width: AppSpacing.md - 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(choice.layer.title, style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _icon(MapPointChoice choice) {
    if (choice.layer.markerStyle == PointMarkerStyle.stationBadge) {
      return StationBadge(kind: stationKindOf(choice.point.name), size: 26);
    }
    return Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: choice.layer.color,
        shape: BoxShape.circle,
      ),
    );
  }
}
