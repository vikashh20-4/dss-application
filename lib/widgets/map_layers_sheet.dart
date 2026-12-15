import 'package:flutter/material.dart';

import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../services/vector_layer_support.dart';
import 'layer_tab_bar.dart';
import 'map_layer_controls.dart';

/// The Map Layers bottom panel.
///
/// The Map screen owns the layer state (which layers are on, how see-through
/// each one is, whether names are shown) and passes it in, plus callbacks, so
/// every change shows on the map straight away. The panel itself only keeps
/// the search text. Layers come from config and are grouped by their `group`.
/// Vector layers that only render on mobile show a badge on web.
class MapLayersSheet extends StatefulWidget {
  final Map<String, bool> enabledLayers;
  final void Function(String layerId, bool value) onLayerChanged;

  /// How see-through each layer is (1 = solid). Missing = 1.
  final Map<String, double> opacities;
  final void Function(String layerId, double value) onOpacityChanged;

  /// Whether each layer's names are shown (only layers with `showLabels`).
  final Map<String, bool> labelsOn;
  final void Function(String layerId, bool value) onLabelsChanged;

  /// Moves the map to show the whole layer.
  final void Function(MapLayerConfig layer) onZoomTo;

  final VoidCallback onTurnOffAll;
  final VoidCallback onReset;
  final VoidCallback onClose;

  /// Extra cards shown at the top of a tab, e.g. the discharge slider of
  /// the Flood maps tab. A tab without one shows only its layers.
  final Map<MapLayerTab, Widget> tabPanels;

  /// The open tab, kept by the Map screen so the panel reopens on it.
  final MapLayerTab tab;
  final ValueChanged<MapLayerTab> onTabChanged;

  const MapLayersSheet({
    super.key,
    required this.enabledLayers,
    required this.onLayerChanged,
    required this.opacities,
    required this.onOpacityChanged,
    required this.labelsOn,
    required this.onLabelsChanged,
    required this.onZoomTo,
    required this.onTurnOffAll,
    required this.onReset,
    required this.onClose,
    this.tabPanels = const {},
    this.tab = MapLayerTab.layers,
    required this.onTabChanged,
  });

  @override
  State<MapLayersSheet> createState() => _MapLayersSheetState();
}

class _MapLayersSheetState extends State<MapLayersSheet> {
  String _search = '';
  MapLayerTab get _tab => widget.tab;

  /// The tabs this app has: a tab is shown when it has layers or a panel.
  List<MapLayerTab> get _tabs => [
    for (final tab in MapLayerTab.values)
      if (widget.tabPanels.containsKey(tab) ||
          activeConfig.mapLayers.any((l) => l.tab == tab && !l.alwaysOn))
        tab,
  ];

  Widget? get _panel => widget.tabPanels[_tab];

  @override
  Widget build(BuildContext context) {
    final config = activeConfig;
    final texts = config.layersTexts;
    final groups = _groupedLayers(config);
    final togglable = [
      for (final l in config.mapLayers)
        if (!l.alwaysOn) l,
    ];
    final activeCount = togglable
        .where((l) => widget.enabledLayers[l.id] ?? false)
        .length;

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
            if (_tabs.length > 1) _tabBar(config),
            _searchRow(texts, activeCount),
            Expanded(
              child: groups.isEmpty && !_showsPanel
                  ? _noMatches(texts)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.lg,
                      ),
                      children: [
                        if (_showsPanel) ...[
                          _panel!,
                          const SizedBox(height: AppSpacing.md),
                        ],
                        for (final entry in groups.entries) ...[
                          _sectionLabel(entry.key, entry.value),
                          const SizedBox(height: AppSpacing.sm),
                          _groupCard(entry.value, texts),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    ),
            ),
            _actionsBar(texts),
          ],
        ),
      ),
    );
  }

  /// Groups layers by their `group`, keeping the config order. Always-on
  /// layers (e.g. the India boundary) have no toggle, so they are left out.
  /// Only layers whose name or group matches the search are kept.
  Map<String, List<MapLayerConfig>> _groupedLayers(AppConfig config) {
    final query = _search.trim().toLowerCase();
    final map = <String, List<MapLayerConfig>>{};
    for (final layer in config.mapLayers) {
      if (layer.alwaysOn) continue;
      if (layer.tab != _tab) continue; // only the chosen tab's layers
      final matches =
          query.isEmpty ||
          layer.title.toLowerCase().contains(query) ||
          layer.group.toLowerCase().contains(query);
      if (!matches) continue;
      map.putIfAbsent(layer.group, () => []).add(layer);
    }
    return map;
  }

  /// A tab's panel shows while not searching.
  bool get _showsPanel => _panel != null && _search.trim().isEmpty;

  /// "Map layers" | "Flood maps" | "Rain & stations".
  Widget _tabBar(AppConfig config) {
    final tabs = _tabs;
    String label(MapLayerTab tab) => switch (tab) {
      MapLayerTab.layers => config.floodLibrary.tabLayers,
      MapLayerTab.flood => config.floodLibrary.tabFlood,
      MapLayerTab.rain => config.rain.tabRain,
    };
    IconData icon(MapLayerTab tab) => switch (tab) {
      MapLayerTab.layers => Icons.layers_outlined,
      MapLayerTab.flood => Icons.flood_outlined,
      MapLayerTab.rain => Icons.thunderstorm_outlined,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: LayerTabBar(
        labels: [for (final t in tabs) label(t)],
        icons: [for (final t in tabs) icon(t)],
        selectedIndex: tabs.indexOf(_tab),
        onChanged: (i) => widget.onTabChanged(tabs[i]),
      ),
    );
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
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.layers_rounded,
              size: 21,
              color: AppColors.accentDark,
            ),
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
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.textMuted,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: widget.onClose,
            icon: const Icon(Icons.close_rounded),
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  /// The search box, with a "Turn off all" button beside it.
  Widget _searchRow(LayersTexts texts, int activeCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 42,
              child: TextField(
                onChanged: (value) => setState(() => _search = value),
                style: AppTextStyles.body.copyWith(fontSize: 14),
                decoration: InputDecoration(
                  hintText: texts.searchHint,
                  hintStyle: AppTextStyles.body.copyWith(
                    fontSize: 14,
                    color: AppColors.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceMuted,
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton.icon(
            onPressed: activeCount == 0 ? null : widget.onTurnOffAll,
            icon: const Icon(Icons.layers_clear_outlined, size: 18),
            label: Text(texts.turnOffAllButton),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              textStyle: AppTextStyles.label.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _noMatches(LayersTexts texts) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          texts.noMatches,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
      ),
    );
  }

  Widget _sectionLabel(String group, List<MapLayerConfig> layers) {
    final on = layers.where((l) => widget.enabledLayers[l.id] ?? false).length;
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: 2),
      child: Row(
        children: [
          Icon(_groupIcon(group), size: 15, color: AppColors.brandInkSoft),
          const SizedBox(width: 7),
          // A long group name is cut with "…" so the count still shows.
          Flexible(
            child: Text(
              group.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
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

  /// One layer: swatch, name and on/off switch. When the layer is on, a
  /// second line shows its controls (names, zoom to layer, opacity).
  Widget _layerRow(
    MapLayerConfig layer,
    LayersTexts texts, {
    required bool last,
  }) {
    final on = widget.enabledLayers[layer.id] ?? false;
    final mobileOnly =
        layer.kind == MapLayerKind.vectorTile && !vectorLayersSupported;

    return Material(
      color: on ? AppColors.accentSoft : Colors.transparent,
      child: InkWell(
        onTap: () => widget.onLayerChanged(layer.id, !on),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            children: [
              Row(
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
                            color: on
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                        if (mobileOnly) ...[
                          const SizedBox(height: 3),
                          _mobileOnlyBadge(texts.mobileOnlyBadge),
                        ],
                      ],
                    ),
                  ),
                  _switch(on),
                ],
              ),
              if (on)
                MapLayerControls(
                  layer: layer,
                  texts: texts,
                  opacity: widget.opacities[layer.id] ?? 1,
                  onOpacityChanged: (v) => widget.onOpacityChanged(layer.id, v),
                  labelsOn: widget.labelsOn[layer.id] ?? layer.showLabels,
                  onLabelsChanged: (v) => widget.onLabelsChanged(layer.id, v),
                  onZoomTo: () => widget.onZoomTo(layer),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The on/off switch (the whole row is the tap target).
  Widget _switch(bool on) {
    return IgnorePointer(
      child: Switch(
        value: on,
        onChanged: (_) {},
        activeThumbColor: AppColors.primary,
        activeTrackColor: AppColors.accent,
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: AppColors.border,
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
          const Icon(
            Icons.smartphone_rounded,
            size: 11,
            color: Color(0xFFB4740F),
          ),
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
    if (g.contains('dam break') || g.contains('spillway')) {
      return Icons.warning_amber_rounded;
    }
    if (g.contains('station')) return Icons.sensors_rounded;
    if (g.contains('rainfall')) return Icons.thunderstorm_rounded;
    if (g.contains('river') || g.contains('drain')) return Icons.water_rounded;
    if (g.contains('infra') || g.contains('dam')) return Icons.domain_rounded;
    if (g.contains('flood')) return Icons.flood_rounded;
    if (g.contains('basin')) return Icons.terrain_rounded;
    if (g.contains('admin') || g.contains('boundar')) return Icons.map_rounded;
    if (g.contains('terrain') || g.contains('land')) {
      return Icons.landscape_rounded;
    }
    if (g.contains('forecast') || g.contains('rain')) {
      return Icons.water_drop_rounded;
    }
    return Icons.layers_rounded;
  }

  Widget _actionsBar(LayersTexts texts) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            OutlinedButton.icon(
              onPressed: widget.onReset,
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: Text(texts.resetButton),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton(
                onPressed: widget.onClose,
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
