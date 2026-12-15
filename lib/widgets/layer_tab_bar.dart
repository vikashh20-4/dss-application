import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';

/// A row of pill tabs: the tabs of the Layers panel ("Map layers", "Flood
/// maps", "Rain & stations"), or a small choice like the weather model.
/// The chosen tab is a navy pill; the others are plain text. [icons] may be
/// empty. With 3 or more tabs that have icons, each icon sits above its
/// label so long names still fit on a phone.
class LayerTabBar extends StatelessWidget {
  final List<String> labels;
  final List<IconData> icons;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const LayerTabBar({
    super.key,
    required this.labels,
    this.icons = const [],
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.brandCanvas,
        borderRadius: BorderRadius.circular(_stacked ? 21 : AppRadius.pill),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) Expanded(child: _tab(i)),
        ],
      ),
    );
  }

  bool get _stacked => icons.isNotEmpty && labels.length > 2;

  Widget _tab(int index) {
    final selected = index == selectedIndex;
    final color = selected ? AppColors.onPrimary : AppColors.brandInk;
    final icon = index < icons.length
        ? Icon(icons[index], size: _stacked ? 18 : 17, color: color)
        : null;
    final label = Text(
      labels[index],
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.label.copyWith(
        fontSize: _stacked ? 11.5 : 13,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: _stacked ? 50 : 38,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(_stacked ? 18 : AppRadius.pill),
        ),
        child: _stacked
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [?icon, const SizedBox(height: 2), label],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[icon, const SizedBox(width: 6)],
                  Flexible(child: label),
                ],
              ),
      ),
    );
  }
}
