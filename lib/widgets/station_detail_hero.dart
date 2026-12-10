import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/station_style.dart';
import 'brand_hero_art.dart';
import 'fade_slide_in.dart';

/// The navy header of a station's detail page: back / refresh / favourite
/// buttons, a freshness pill, the station's icon and name, and its type chips,
/// over the drifting terrain lines. An optional [overlap] widget (the row of
/// live numbers) floats across the lower edge.
class StationDetailHero extends StatelessWidget {
  final String name;
  final String subtitle; // e.g. "ID 73B13F76 · Godavari"
  final StationStyle style;
  final List<String> typeParts;
  final Widget? statusPill;
  final bool isFavourite;
  final bool refreshing;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  /// The favourite star; leave it null to hide the star (e.g. forecast stations
  /// cannot be favourited).
  final VoidCallback? onToggleFavourite;
  final Widget? overlap;

  const StationDetailHero({
    super.key,
    required this.name,
    required this.subtitle,
    required this.style,
    required this.typeParts,
    required this.refreshing,
    required this.onBack,
    required this.onRefresh,
    this.isFavourite = false,
    this.onToggleFavourite,
    this.statusPill,
    this.overlap,
  });

  // Fixed sizes, so the overlapping row can be placed exactly.
  static const double _actionRow = 40;
  static const double _riverBand = 36;
  static const double _titleBlock = 60;
  static const double _chipsRow = 30;
  static const double overlapDepth = 70;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    final hasOverlap = overlap != null;
    final heroHeight = topInset +
        10 +
        _actionRow +
        _riverBand +
        _titleBlock +
        14 +
        _chipsRow +
        18 +
        (hasOverlap ? overlapDepth : 0);
    // The river runs in the upper part of the clear band, away from the name.
    final riverY = topInset + 10 + _actionRow + _riverBand * 0.4;

    return SizedBox(
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: heroHeight,
            child: _hero(topInset, riverY / heroHeight),
          ),
          if (hasOverlap)
            Padding(
              padding: EdgeInsets.only(top: heroHeight - overlapDepth),
              child: overlap,
            )
          else
            SizedBox(height: heroHeight),
        ],
      ),
    );
  }

  Widget _hero(double topInset, double riverFraction) {
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brandNavyDeep,
            AppColors.brandNavy,
            AppColors.brandNavyLift,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: BrandHeroArt(riverFraction: riverFraction)),
          Padding(
            padding: EdgeInsets.fromLTRB(16, topInset + 10, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: _actionRow, child: _actionRowWidgets()),
                const SizedBox(height: _riverBand),
                SizedBox(
                  height: _titleBlock,
                  child: FadeSlideIn(offsetY: 12, child: _titleRow()),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: _chipsRow,
                  child: FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    offsetY: 10,
                    child: _chips(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionRowWidgets() {
    return Row(
      children: [
        _glassButton(Icons.arrow_back_rounded, onBack),
        const Spacer(),
        if (statusPill != null) ...[
          statusPill!,
          const SizedBox(width: 10),
        ],
        _glassButton(
          Icons.refresh_rounded,
          refreshing ? null : onRefresh,
          spinning: refreshing,
        ),
        if (onToggleFavourite != null) ...[
          const SizedBox(width: 8),
          _glassButton(
            isFavourite ? Icons.star_rounded : Icons.star_outline_rounded,
            onToggleFavourite,
            color: isFavourite ? AppColors.warning : Colors.white,
          ),
        ],
      ],
    );
  }

  /// A round, see-through button.
  Widget _glassButton(IconData icon, VoidCallback? onTap,
      {Color color = Colors.white, bool spinning = false}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 40,
        width: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Center(
          child: spinning
              ? const SizedBox(
                  height: 17,
                  width: 17,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : Icon(icon, size: 21, color: color),
        ),
      ),
    );
  }

  Widget _titleRow() {
    return Row(
      children: [
        Container(
          height: 58,
          width: 58,
          decoration: BoxDecoration(
            color: style.color.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Icon(style.icon, size: 29, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 26,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.6,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.brandSky,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chips() {
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final part in typeParts)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: Text(
                  part,
                  style: AppTextStyles.label.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
