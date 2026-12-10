import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import 'brand_hero_art.dart';
import 'fade_slide_in.dart';
import 'navbar_lockup.dart';

/// The navy header of the Home screen: the shared navbar at the top, over the
/// same drifting terrain lines as the login screen. The stat cards overlap its
/// lower edge.
class HomeHero extends StatelessWidget {
  final double topInset; // status-bar height (the hero draws behind it)
  final double height; // total hero height, including the status bar
  final double bottomReserve; // space left free for cards overlapping below

  /// Where the navbar ends, measured from the bottom of the status bar:
  /// 10px of top padding plus the lockup (about 52px).
  static const double _navbarBottom = 62;

  const HomeHero({
    super.key,
    required this.topInset,
    required this.height,
    required this.bottomReserve,
  });

  @override
  Widget build(BuildContext context) {
    // The river line runs in the clear band between the navbar and the cards.
    final bandHeight = height - topInset - _navbarBottom - bottomReserve;
    final riverY = topInset + _navbarBottom + bandHeight / 2;

    return Container(
      height: height,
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
          Positioned.fill(child: BrandHeroArt(riverFraction: riverY / height)),
          // Same padding as the navbar on the other pages, so it lines up.
          Padding(
            padding: EdgeInsets.fromLTRB(16, topInset + 10, 16, 0),
            child: const FadeSlideIn(
              offsetY: 10,
              child: NavbarLockup(),
            ),
          ),
        ],
      ),
    );
  }
}
