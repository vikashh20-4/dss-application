import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import 'brand_hero_art.dart';
import 'fade_slide_in.dart';
import 'navbar_lockup.dart';

/// The connected header of a page (Stations, Alerts): one navy block that holds
/// the navbar, the drifting terrain lines and the page title, exactly like the
/// Home screen. An optional [overlap] widget (a search box, a summary card)
/// floats across the lower edge of the block.
class PageHero extends StatelessWidget {
  final String? title; // null = no title row (e.g. the profile page)
  final String? subtitle;
  final Widget? trailing; // a small widget on the right of the title
  final Widget? overlap; // floats over the bottom edge of the navy block

  /// How far the [overlap] widget reaches up into the navy block.
  final double overlapDepth;

  const PageHero({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    this.overlap,
    this.overlapDepth = 28,
  });

  // Fixed sizes, so the overlapping widget can be placed exactly.
  static const double _lockupHeight = 52; // the navbar lockup
  static const double _riverBand = 40; // clear space where the river runs
  static const double _titleHeight = 54; // title + subtitle
  static const double _bottomGap = 16;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    final hasOverlap = overlap != null;
    final hasTitle = title != null;
    final heroHeight = topInset +
        10 +
        _lockupHeight +
        _riverBand +
        (hasTitle ? _titleHeight + _bottomGap : 0) +
        (hasOverlap ? overlapDepth : 0);

    // The river line runs in the clear band between the navbar and the title.
    final riverY = topInset + 10 + _lockupHeight + _riverBand / 2;

    return SizedBox(
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none, // let the overlap's shadow spill out
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: heroHeight,
            child: _hero(
                topInset, heroHeight, riverY / heroHeight, hasTitle),
          ),
          if (hasOverlap)
            Padding(
              padding:
                  EdgeInsets.fromLTRB(16, heroHeight - overlapDepth, 16, 0),
              child: overlap,
            )
          else
            SizedBox(height: heroHeight),
        ],
      ),
    );
  }

  Widget _hero(double topInset, double height, double riverFraction,
      bool hasTitle) {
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
            // Same padding as the plain navbar, so the lockup lines up.
            padding: EdgeInsets.fromLTRB(16, topInset + 10, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(
                  height: _lockupHeight,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: NavbarLockup(),
                  ),
                ),
                const SizedBox(height: _riverBand),
                if (hasTitle)
                  SizedBox(
                    height: _titleHeight,
                    child: FadeSlideIn(
                      offsetY: 12,
                      child: _titleRow(title!),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _titleRow(String title) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 28,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.7,
                  color: Colors.white,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.brandSky,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}
