import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// The content of the top navbar: the droplet logo, the division name in bold
/// (it may wrap to two lines) and the app name in small text under it.
///
/// Every page uses this same widget, on a navy background, so the navbar looks
/// identical everywhere. It reads its text from the active config.
class NavbarLockup extends StatelessWidget {
  const NavbarLockup({super.key});

  @override
  Widget build(BuildContext context) {
    final config = activeConfig;
    return Row(
      children: [
        Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.brandBlue, AppColors.brandTeal],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppColors.brandBlue.withValues(alpha: 0.45),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(Icons.water_drop_rounded,
              color: Colors.white, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                config.agencyDivision,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                  height: 1.2,
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                config.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  color: Colors.white.withValues(alpha: 0.64),
                  fontSize: 11.5,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
