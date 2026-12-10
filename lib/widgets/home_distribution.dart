import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import 'section_header.dart';

/// "Station Types": how the network splits by station type, as bars that grow
/// in when they appear. Shows the biggest few and can expand to show all.
class HomeDistribution extends StatefulWidget {
  final List<MapEntry<String, int>> types; // biggest first
  final int total;

  const HomeDistribution({super.key, required this.types, required this.total});

  @override
  State<HomeDistribution> createState() => _HomeDistributionState();
}

class _HomeDistributionState extends State<HomeDistribution> {
  static const int _collapsedCount = 5;
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final texts = activeConfig.dashboard;
    final types = widget.types;
    if (types.isEmpty) return const SizedBox.shrink();

    final visible = _showAll ? types : types.take(_collapsedCount).toList();
    final maxCount = types.first.value;
    final canExpand = types.length > _collapsedCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: texts.typesTitle,
            subtitle: texts.typesSubtitle,
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.brandLine),
              boxShadow: [
                BoxShadow(
                  color: AppColors.brandNavy.withValues(alpha: 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  for (var i = 0; i < visible.length; i++)
                    _row(i, visible[i], maxCount),
                  if (canExpand) _toggle(texts, types.length),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(int index, MapEntry<String, int> entry, int maxCount) {
    final fraction = maxCount == 0 ? 0.0 : entry.value / maxCount;
    final percent =
        widget.total == 0 ? 0 : (entry.value * 100 / widget.total).round();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.key,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.brandNavy,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
              ),
              Text(
                '${entry.value}',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.brandNavy,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              SizedBox(
                width: 42,
                child: Text(
                  '$percent%',
                  textAlign: TextAlign.right,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.brandInkSoft,
                    fontSize: 12,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              color: AppColors.brandCanvas,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: fraction),
                // Each bar takes a little longer than the one above it.
                duration: Duration(milliseconds: 650 + index * 90),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => FractionallySizedBox(
                  widthFactor: v,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.brandNavyLift, AppColors.brandBlue],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggle(DashboardTexts texts, int count) {
    return GestureDetector(
      onTap: () => setState(() => _showAll = !_showAll),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _showAll ? texts.showLess : '${texts.showAll} ($count)',
              style: AppTextStyles.label.copyWith(
                color: AppColors.brandBlue,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: _showAll ? 0.5 : 0,
              duration: const Duration(milliseconds: 300),
              child: const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: AppColors.brandBlue),
            ),
          ],
        ),
      ),
    );
  }
}
