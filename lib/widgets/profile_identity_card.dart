import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// The identity card at the top of the profile page: a white card with the
/// name and organisation, and a round avatar centred on its top edge.
///
/// It is meant to be used as the `overlap` of [PageHero] with an
/// `overlapDepth` of [avatarRadius], so the avatar sits exactly on the seam
/// between the navy header and the white card.
class ProfileIdentityCard extends StatelessWidget {
  final String name;
  final String organisation;

  const ProfileIdentityCard({
    super.key,
    required this.name,
    required this.organisation,
  });

  static const double avatarSize = 96;
  static const double avatarRadius = avatarSize / 2;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // The card starts half an avatar below the top of this widget.
        Padding(
          padding: const EdgeInsets.only(top: avatarRadius),
          child: _card(),
        ),
        _avatar(initial),
      ],
    );
  }

  Widget _card() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, avatarRadius + 14, 20, 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.brandLine),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.1),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 27,
              height: 1.1,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.7,
              color: AppColors.brandNavy,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 3,
            width: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.brandBlue, AppColors.brandTeal],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            organisation,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.brandInk,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// A round gradient avatar with a white ring, so it stands out on both the
  /// navy header and the white card.
  Widget _avatar(String initial) {
    return Container(
      height: avatarSize,
      width: avatarSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandBlue, AppColors.brandTeal],
        ),
        border: Border.all(color: Colors.white, width: 5),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Text(
        initial,
        style: const TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 40,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          height: 1,
        ),
      ),
    );
  }
}
