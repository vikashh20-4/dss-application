import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// A small two-way switch with a navy thumb that slides to the chosen side
/// (used for Light / Dark).
class SegmentedToggle extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const SegmentedToggle({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  static const double _segmentWidth = 64;
  static const double _height = 38;
  static const Duration _speed = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _height + 6,
      width: _segmentWidth * labels.length + 6,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.brandCanvas,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Stack(
        children: [
          // The thumb.
          AnimatedPositioned(
            duration: _speed,
            curve: Curves.easeOutCubic,
            left: selectedIndex * _segmentWidth,
            top: 0,
            width: _segmentWidth,
            height: _height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.brandNavy, AppColors.brandNavyLift],
                ),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandNavy.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: SizedBox(
                    width: _segmentWidth,
                    height: _height,
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: _speed,
                        style: AppTextStyles.label.copyWith(
                          color: i == selectedIndex
                              ? Colors.white
                              : AppColors.brandInk,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                          letterSpacing: 0.1,
                        ),
                        child: Text(labels[i]),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
