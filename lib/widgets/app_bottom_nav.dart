import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// The bottom navigation: a floating white dock. A navy pill slides to the
/// selected tab while its icon pops and the colours fade, with a light tap
/// feedback. Tabs and their icons come from config, so both apps share this.
class AppBottomNav extends StatelessWidget {
  final List<NavItemConfig> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  static const double _barHeight = 68;
  static const Duration _speed = Duration(milliseconds: 320);

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return ColoredBox(
      color: AppColors.brandCanvas,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 10 + bottomInset),
        child: Container(
          height: _barHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.brandLine),
            boxShadow: [
              BoxShadow(
                color: AppColors.brandNavy.withValues(alpha: 0.12),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final slot = c.maxWidth / items.length;
              return Stack(
                children: [
                  // The navy pill that slides under the selected tab.
                  AnimatedPositioned(
                    duration: _speed,
                    curve: Curves.easeOutCubic,
                    left: currentIndex * slot + 6,
                    top: 6,
                    width: slot - 12,
                    height: _barHeight - 14,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.brandNavy, AppColors.brandNavyLift],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.brandNavy.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        SizedBox(
                          width: slot,
                          child: _item(items[i], i == currentIndex, i),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _item(NavItemConfig item, bool active, int index) {
    final color = active ? Colors.white : AppColors.brandInkSoft;
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!active) HapticFeedback.selectionClick();
          onTap(index);
        },
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: active ? 1.14 : 1,
                duration: _speed,
                curve: Curves.easeOutBack,
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: color),
                  duration: _speed,
                  builder: (context, c, _) =>
                      Icon(item.icon, size: 22, color: c),
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: _speed,
                style: AppTextStyles.label.copyWith(
                  color: color,
                  fontSize: 10.5,
                  letterSpacing: 0.2,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
                child: Text(item.label, maxLines: 1, softWrap: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
