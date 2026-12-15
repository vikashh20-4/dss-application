import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../models/flood_library.dart';
import 'layer_tab_bar.dart';

/// The flood extent library card at the top of the Flood maps tab: an on/off
/// switch, Depth / Water surface level, a discharge slider and the water
/// level that discharge gives at each gauge. Like the web portal.
///
/// The Map screen owns the state and draws the flood picture; this card only
/// shows it and reports changes.
class FloodLibraryCard extends StatelessWidget {
  final FloodLibraryTexts texts;
  final FloodLibrary? library; // null while loading or after an error
  final bool loading;
  final bool failed;
  final bool isOn;
  final bool showsWaterLevel; // false = depth
  final int flowIndex; // the chosen discharge in library.flows
  final ValueChanged<bool> onToggle;
  final ValueChanged<bool> onWaterLevelChanged;
  final ValueChanged<int> onFlowChanged;
  final VoidCallback onRetry;

  const FloodLibraryCard({
    super.key,
    required this.texts,
    required this.library,
    required this.loading,
    required this.failed,
    required this.isOn,
    required this.showsWaterLevel,
    required this.flowIndex,
    required this.onToggle,
    required this.onWaterLevelChanged,
    required this.onFlowChanged,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleRow(),
          const SizedBox(height: 4),
          Text(texts.description, style: AppTextStyles.bodySmall),
          const SizedBox(height: AppSpacing.md),
          _body(),
        ],
      ),
    );
  }

  Widget _titleRow() {
    return Row(
      children: [
        const Icon(Icons.flood_rounded, size: 20, color: AppColors.brandBlue),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            texts.title,
            style: AppTextStyles.bodyLarge.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        Switch(
          value: isOn,
          onChanged: library == null ? null : onToggle,
          activeThumbColor: AppColors.onPrimary,
          activeTrackColor: AppColors.primary,
        ),
      ],
    );
  }

  Widget _body() {
    final lib = library;
    if (loading) return _status(texts.loading, loading: true);
    if (failed || lib == null) {
      return Row(
        children: [
          Expanded(child: _status(texts.error)),
          IconButton(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            color: AppColors.primary,
          ),
        ],
      );
    }
    final flow = lib.flows[flowIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayerTabBar(
          labels: [texts.depthLabel, texts.waterLevelLabel],
          icons: const [Icons.water_rounded, Icons.height_rounded],
          selectedIndex: showsWaterLevel ? 1 : 0,
          onChanged: (i) => onWaterLevelChanged(i == 1),
        ),
        const SizedBox(height: AppSpacing.sm),
        _sliderRow(lib, flow),
        const SizedBox(height: AppSpacing.sm),
        Text(
          texts.levelsHeading,
          style: AppTextStyles.label.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        _levels(lib, flow),
      ],
    );
  }

  /// [‹] slider [›]  850 m³/s
  Widget _sliderRow(FloodLibrary lib, FloodFlow flow) {
    final last = lib.flows.length - 1;
    return Row(
      children: [
        IconButton(
          tooltip: texts.smaller,
          onPressed: flowIndex > 0 ? () => onFlowChanged(flowIndex - 1) : null,
          icon: const Icon(Icons.chevron_left_rounded),
          visualDensity: VisualDensity.compact,
        ),
        Expanded(
          child: Slider(
            value: flowIndex.toDouble(),
            min: 0,
            max: last.toDouble(),
            divisions: last > 0 ? last : null,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.brandLine,
            onChanged: (v) => onFlowChanged(v.round()),
          ),
        ),
        IconButton(
          tooltip: texts.larger,
          onPressed: flowIndex < last
              ? () => onFlowChanged(flowIndex + 1)
              : null,
          icon: const Icon(Icons.chevron_right_rounded),
          visualDensity: VisualDensity.compact,
        ),
        SizedBox(
          width: 92,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: flow.dischargeText,
                  style: AppTextStyles.heading2.copyWith(
                    fontSize: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextSpan(
                  text: ' ${texts.dischargeUnit}',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  /// One small tile per gauge: its name and the water level.
  Widget _levels(FloodLibrary lib, FloodFlow flow) {
    return Row(
      children: [
        for (var i = 0; i < lib.gauges.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: _levelTile(lib.gauges[i], flow)),
        ],
      ],
    );
  }

  Widget _levelTile(FloodGauge gauge, FloodFlow flow) {
    final level = flow.levels[gauge.key];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.brandCanvas,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            gauge.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.label.copyWith(fontSize: 11),
          ),
          Text(
            level == null ? '—' : '${level.toStringAsFixed(2)} m',
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _status(String text, {bool loading = false}) {
    return Row(
      children: [
        if (loading) ...[
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.body.copyWith(
              fontSize: 13,
              color: loading ? AppColors.textSecondary : AppColors.danger,
            ),
          ),
        ),
      ],
    );
  }
}
