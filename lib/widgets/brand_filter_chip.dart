import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// A pill-shaped filter button. When selected it fills with its colour (navy
/// by default) and gets a soft shadow; the change is animated. It can show a
/// small icon or colour dot on the left and a count badge on the right.
class BrandFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? dotColor; // a small coloured dot (e.g. alert severity)
  final Color? accent; // the colour used when selected (default: navy)
  final int? count;

  const BrandFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.dotColor,
    this.accent,
    this.count,
  });

  static const Duration _speed = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final fill = accent ?? AppColors.brandNavy;
    final textColor = selected ? Colors.white : AppColors.brandInk;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: _speed,
        curve: Curves.easeOutCubic,
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? fill : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? fill : AppColors.brandLine),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: fill.withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : const [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: selected ? Colors.white : (accent ?? AppColors.brandInkSoft),
              ),
              const SizedBox(width: 6),
            ],
            if (dotColor != null) ...[
              Container(
                height: 8,
                width: 8,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
            ],
            AnimatedDefaultTextStyle(
              duration: _speed,
              style: AppTextStyles.label.copyWith(
                color: textColor,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
                letterSpacing: 0.1,
              ),
              child: Text(label),
            ),
            if (count != null) ...[
              const SizedBox(width: 7),
              AnimatedContainer(
                duration: _speed,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.2)
                      : AppColors.brandCanvas,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: AnimatedDefaultTextStyle(
                  duration: _speed,
                  style: AppTextStyles.label.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                    letterSpacing: 0,
                  ),
                  child: Text('$count'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
