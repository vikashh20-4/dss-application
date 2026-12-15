import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';

/// A map-style switcher like common web maps: a small square showing the
/// current basemap in the corner; tapping it opens a row of basemap thumbnails
/// (with labels and a check on the selected one). Picking one switches the map.
class BasemapSelector extends StatefulWidget {
  final List<BasemapConfig> basemaps;
  final int selectedIndex;
  final double centerLat;
  final double centerLng;
  final ValueChanged<int> onSelected;

  const BasemapSelector({
    super.key,
    required this.basemaps,
    required this.selectedIndex,
    required this.centerLat,
    required this.centerLng,
    required this.onSelected,
  });

  @override
  State<BasemapSelector> createState() => _BasemapSelectorState();
}

class _BasemapSelectorState extends State<BasemapSelector> {
  bool _open = false;

  /// A representative tile URL for a basemap, used as its thumbnail.
  String _thumbUrl(BasemapConfig b) {
    const z = 5; // regional overview
    final n = 1 << z;
    final x = (((widget.centerLng + 180) / 360) * n).floor().clamp(0, n - 1);
    final latRad = widget.centerLat * math.pi / 180;
    final y =
        ((1 - (math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi)) /
                2 *
                n)
            .floor()
            .clamp(0, n - 1);
    return b.urlTemplate
        .replaceAll('{s}', b.subdomains.isEmpty ? '' : b.subdomains.first)
        .replaceAll('{z}', '$z')
        .replaceAll('{x}', '$x')
        .replaceAll('{y}', '$y');
  }

  Widget _thumbImage(BasemapConfig b, double size) {
    return Image.network(
      _thumbUrl(b),
      width: size,
      height: size,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        color: AppColors.surfaceMuted,
        child: const Icon(
          Icons.map_outlined,
          size: 20,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_open) return _collapsed();
    return _expanded(context);
  }

  // The small corner square showing the current map.
  Widget _collapsed() {
    final current = widget.basemaps[widget.selectedIndex];
    return GestureDetector(
      onTap: () => setState(() => _open = true),
      child: _card(
        child: SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _thumbImage(current, 64),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  color: const Color(0x99000000),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(
                    current.name,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.label.copyWith(
                      color: Colors.white,
                      fontSize: 10,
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

  // The expanded row of all basemaps.
  Widget _expanded(BuildContext context) {
    final maxW = MediaQuery.of(context).size.width - AppSpacing.md * 2;
    return _card(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true, // newest options grow toward the left from the corner
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < widget.basemaps.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                _option(i),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(int i) {
    final b = widget.basemaps[i];
    final selected = i == widget.selectedIndex;
    return GestureDetector(
      onTap: () {
        widget.onSelected(i);
        setState(() => _open = false);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: selected ? AppColors.primary : AppColors.border,
                      width: selected ? 2.5 : 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md - 1),
                    child: _thumbImage(b, 68),
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(2),
                    child: const Icon(
                      Icons.check,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: 68,
            child: Text(
              b.name,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label.copyWith(
                fontSize: 10,
                color: selected ? AppColors.primary : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      padding: padding ?? EdgeInsets.zero,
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md - 1),
        child: child,
      ),
    );
  }
}
