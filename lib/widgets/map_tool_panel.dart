import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../core/geo_distance.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../models/terrain_profile.dart';
import 'ground_profile_chart.dart';
import 'map_bottom_card.dart';

/// The two drawing tools on the map.
enum MapTool { measure, profile }

/// The card at the bottom of the map while a drawing tool is in use.
///
/// It shows what to do next, the total length of the line, Undo / Clear /
/// Close buttons and, for the Ground profile tool, the profile chart.
/// The Map screen owns the points and the profile; this card only shows them.
class MapToolPanel extends StatelessWidget {
  final MapTool tool;
  final List<LatLng> points;
  final MapToolsTexts texts;
  final VoidCallback onUndo;
  final VoidCallback onClear;
  final VoidCallback onClose;

  /// Ground profile only.
  final VoidCallback onShowProfile;
  final TerrainProfile? profile;
  final bool profileLoading;
  final bool profileFailed;

  const MapToolPanel({
    super.key,
    required this.tool,
    required this.points,
    required this.texts,
    required this.onUndo,
    required this.onClear,
    required this.onClose,
    required this.onShowProfile,
    this.profile,
    this.profileLoading = false,
    this.profileFailed = false,
  });

  @override
  Widget build(BuildContext context) {
    return MapBottomCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleRow(),
          _summaryRow(),
          if (tool == MapTool.profile) _profileArea(),
        ],
      ),
    );
  }

  /// Tool name on the left, Undo / Clear / Close on the right.
  Widget _titleRow() {
    final title = tool == MapTool.measure
        ? texts.measureTitle
        : texts.profileTitle;
    return Row(
      children: [
        Icon(
          tool == MapTool.measure
              ? Icons.straighten_rounded
              : Icons.area_chart_outlined,
          size: 18,
          color: AppColors.primary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.bodyLarge.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        _iconButton(
          Icons.undo_rounded,
          texts.undo,
          points.isEmpty ? null : onUndo,
        ),
        _iconButton(
          Icons.delete_outline_rounded,
          texts.clear,
          points.isEmpty ? null : onClear,
        ),
        _iconButton(Icons.close_rounded, texts.close, onClose),
      ],
    );
  }

  /// The hint, or the total length once there is a line.
  Widget _summaryRow() {
    if (points.length < 2) {
      return Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: Text(
          points.isEmpty ? texts.tapToAddPoints : texts.tapToAddMore,
          style: AppTextStyles.body.copyWith(fontSize: 13.5),
        ),
      );
    }
    return Row(
      children: [
        Text(
          '${texts.totalLabel} ',
          style: AppTextStyles.body.copyWith(fontSize: 13.5),
        ),
        Text(
          formatDistance(lineLengthMetres(points), texts),
          style: AppTextStyles.heading2.copyWith(
            fontSize: 20,
            color: AppColors.textPrimary,
          ),
        ),
        const Spacer(),
        if (tool == MapTool.profile && profile == null && !profileLoading)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: FilledButton.icon(
              onPressed: onShowProfile,
              icon: const Icon(Icons.show_chart_rounded, size: 18),
              label: Text(texts.showProfile),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
      ],
    );
  }

  /// The chart, or a "reading" / error line while there is no chart.
  Widget _profileArea() {
    if (profileLoading) {
      return _statusLine(texts.loadingProfile, loading: true);
    }
    if (profileFailed) return _statusLine(texts.profileError);
    final p = profile;
    if (p == null) return const SizedBox.shrink();
    final heights = p.knownElevations;
    final low = heights.reduce((a, b) => a < b ? a : b);
    final high = heights.reduce((a, b) => a > b ? a : b);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, right: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${texts.lowestLabel} ${low.round()} ${texts.elevationUnit}'
            '  ·  ${texts.highestLabel} ${high.round()} ${texts.elevationUnit}',
            style: AppTextStyles.label.copyWith(letterSpacing: 0.2),
          ),
          const SizedBox(height: AppSpacing.sm),
          GroundProfileChart(profile: p, texts: texts),
        ],
      ),
    );
  }

  Widget _statusLine(String text, {bool loading = false}) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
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
      ),
    );
  }

  Widget _iconButton(IconData icon, String tooltip, VoidCallback? onTap) {
    return MapCardIconButton(icon: icon, tooltip: tooltip, onPressed: onTap);
  }
}
