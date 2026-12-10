import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';

/// A compact time scrubber for the rainfall overlay.
///
/// It steps through the forecast in 3-hour jumps between [minTime] and
/// [maxTime], and has a play button that auto-advances. Times are UTC; they
/// are shown in the viewer's local time for readability.
class WeatherTimeSlider extends StatelessWidget {
  final DateTime minTime;
  final DateTime maxTime;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool isPlaying;
  final VoidCallback onPlayToggle;

  const WeatherTimeSlider({
    super.key,
    required this.minTime,
    required this.maxTime,
    required this.value,
    required this.onChanged,
    required this.isPlaying,
    required this.onPlayToggle,
  });

  /// One forecast step.
  static const Duration step = Duration(hours: 3);

  int get _stepCount {
    final steps = maxTime.difference(minTime).inHours ~/ 3;
    return steps < 1 ? 1 : steps;
  }

  int get _currentIndex {
    final i = value.difference(minTime).inHours ~/ 3;
    return i.clamp(0, _stepCount);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 6,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Play / pause.
            Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPlayToggle,
                child: SizedBox(
                  height: 40,
                  width: 40,
                  child: Icon(
                    isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Slider + the selected time label under it.
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      activeTrackColor: AppColors.primary,
                      inactiveTrackColor: AppColors.border,
                      thumbColor: AppColors.primary,
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 14),
                    ),
                    child: Slider(
                      min: 0,
                      max: _stepCount.toDouble(),
                      divisions: _stepCount,
                      value: _currentIndex.toDouble(),
                      onChanged: (v) {
                        final next = minTime.add(step * v.round());
                        onChanged(next);
                      },
                    ),
                  ),
                  Text(
                    _formatLabel(value.toLocal()),
                    style: AppTextStyles.label
                        .copyWith(color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// "14 Aug, 11:30 AM"
  String _formatLabel(DateTime t) {
    final month = _months[t.month - 1];
    final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final ampm = t.hour < 12 ? 'AM' : 'PM';
    final minute = t.minute.toString().padLeft(2, '0');
    return '${t.day} $month, $hour12:$minute $ampm';
  }
}
