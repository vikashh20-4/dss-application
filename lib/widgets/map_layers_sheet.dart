import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../services/vector_layer_support.dart';

/// The Map Layers bottom panel.
///
/// A controlled widget: the Map screen owns which layers are on and passes it
/// in, plus callbacks. Toggling a layer updates the map live (the "Done" button
/// only closes the sheet). Layers come from config and are grouped by their
/// `group` field. Vector layers that only render on mobile show a badge on web,
/// so the user understands why enabling them does nothing there.
class MapLayersSheet extends StatelessWidget {
  final Map<String, bool> enabledLayers;
  final void Function(String layerId, bool value) onLayerChanged;
  final VoidCallback onReset;
  final VoidCallback onClose;

  const MapLayersSheet({
    super.key,
    required this.enabledLayers,
    required this.onLayerChanged,
    required this.onReset,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final config = activeConfig;
    final groups = _groupedLayers(config);
    final togglable = [
      for (final l in config.mapLayers)
        if (!l.alwaysOn) l,
    ];
    final activeCount =
        togglable.where((l) => enabledLayers[l.id] ?? false).length;

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.74,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            _handle(),
            _header(config, activeCount, togglable.length),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.lg),
                children: [
                  for (final entry in groups.entries) ...[
                    _sectionLabel(entry.key, entry.value),
                    const SizedBox(height: AppSpacing.sm),
                    _groupCard(entry.value, config.layersTexts),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            ),
            _actionsBar(config.layersTexts),
          ],
        ),
      ),
    );
  }

  /// Groups layers by their `group`, keeping the config order. Always-on
  /// layers (e.g. the India boundary) have no toggle, so they are left out.
  Map<String, List<MapLayerConfig>> _groupedLayers(AppConfig config) {
    final map = <String, List<MapLayerConfig>>{};
    for (final layer in config.mapLayers) {
      if (layer.alwaysOn) continue;
      map.putIfAbsent(layer.group, () => []).add(layer);
    }
    return map;
  }

  Widget _handle() {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
      height: 4,
      width: 36,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }

  Widget _header(AppConfig config, int active, int total) {
    final texts = config.layersTexts;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.xs, AppSpacing.sm, AppSpacing.md),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.layers_rounded,
                size: 21, color: AppColors.accentDark),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${config.appName} ${texts.titleSuffix}',
                  style: AppTextStyles.heading2.copyWith(fontSize: 18),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '$active / $total ${texts.activeLabel}',
                  style: AppTextStyles.label
                      .copyWith(color: AppColors.textMuted, letterSpacing: 0.2),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String group, List<MapLayerConfig> layers) {
    final on = layers.where((l) => enabledLayers[l.id] ?? false).length;
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: 2),
      child: Row(
        children: [
          Icon(_groupIcon(group), size: 15, color: AppColors.brandInkSoft),
          const SizedBox(width: 7),
          Text(
            group.toUpperCase(),
            style: AppTextStyles.label.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            on > 0 ? '$on/${layers.length}' : '${layers.length}',
            style: AppTextStyles.label.copyWith(
              color: on > 0 ? AppColors.accentDark : AppColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupCard(List<MapLayerConfig> layers, LayersTexts texts) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < layers.length; i++)
            _layerRow(layers[i], texts, last: i == layers.length - 1),
        ],
      ),
    );
  }

  Widget _layerRow(MapLayerConfig layer, LayersTexts texts, {required bool last}) {
    final on = enabledLayers[layer.id] ?? false;
    final mobileOnly =
        layer.kind == MapLayerKind.vectorTile && !vectorLayersSupported;

    return Material(
      color: on ? AppColors.accentSoft : Colors.transparent,
      child: InkWell(
        onTap: () => onLayerChanged(layer.id, !on),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
          decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              _swatch(layer.color, on),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      layer.title,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontSize: 14.5,
                        fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                        color:
                            on ? AppColors.primary : AppColors.textPrimary,
                      ),
                    ),
                    if (mobileOnly) ...[
                      const SizedBox(height: 3),
                      _mobileOnlyBadge(texts.mobileOnlyBadge),
                    ],
                  ],
                ),
              ),
              IgnorePointer(
                child: Switch(
                  value: on,
                  onChanged: (_) {},
                  activeThumbColor: AppColors.primary,
                  activeTrackColor: AppColors.accent,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: AppColors.border,
                  trackOutlineColor:
                      const WidgetStatePropertyAll(Colors.transparent),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A rounded colour swatch; it gains a ring when the layer is on.
  Widget _swatch(Color color, bool on) {
    return Container(
      height: 16,
      width: 16,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: on ? Colors.white : Colors.white.withValues(alpha: 0.8),
          width: 2,
        ),
        boxShadow: on
            ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6)]
            : null,
      ),
    );
  }

  Widget _mobileOnlyBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.smartphone_rounded, size: 11, color: Color(0xFFB4740F)),
          const SizedBox(width: 4),
          Text(
            text,
            style: AppTextStyles.label.copyWith(
              color: const Color(0xFFB4740F),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  IconData _groupIcon(String group) {
    final g = group.toLowerCase();
    if (g.contains('station')) return Icons.sensors_rounded;
    if (g.contains('river') || g.contains('drain')) return Icons.water_rounded;
    if (g.contains('infra') || g.contains('dam')) return Icons.domain_rounded;
    if (g.contains('basin')) return Icons.terrain_rounded;
    if (g.contains('admin') || g.contains('boundar')) return Icons.map_rounded;
    if (g.contains('terrain') || g.contains('land')) return Icons.landscape_rounded;
    if (g.contains('forecast') || g.contains('rain')) return Icons.water_drop_rounded;
    return Icons.layers_rounded;
  }

  Widget _actionsBar(LayersTexts texts) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            OutlinedButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: Text(texts.resetButton),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton(
                onPressed: onClose,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                ),
                child: Text(texts.applyButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
