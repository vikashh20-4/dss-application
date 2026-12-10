import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// A white rounded card that holds a group of rows, with a thin line between
/// them. Used for the Account, Preferences and About sections.
class SettingsCard extends StatelessWidget {
  final List<Widget> children;

  const SettingsCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.brandLine),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 70, // lines up with the text, not the icon
                color: AppColors.brandCanvas,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// One row: a tinted icon, a title with an optional line under it, and an
/// optional widget on the right (a switch, a badge, a toggle).
///
/// With [valueRow] the small line is the label above and the bigger line is
/// the value (used for "Email / admin@famsds.com").
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool valueRow;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.iconColor = AppColors.brandBlue,
    this.valueRow = false,
  });

  @override
  Widget build(BuildContext context) {
    final titleStyle = valueRow
        ? AppTextStyles.label.copyWith(
            color: AppColors.brandInkSoft,
            fontSize: 12,
            letterSpacing: 0.3,
          )
        : AppTextStyles.bodyLarge.copyWith(
            color: AppColors.brandNavy,
            fontWeight: FontWeight.w600,
            fontSize: 15.5,
            letterSpacing: -0.1,
          );
    final subtitleStyle = valueRow
        ? AppTextStyles.bodyLarge.copyWith(
            color: AppColors.brandNavy,
            fontWeight: FontWeight.w600,
            fontSize: 15,
            height: 1.3,
          )
        : AppTextStyles.bodySmall.copyWith(
            color: AppColors.brandInk,
            fontSize: 12.5,
            height: 1.35,
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 21, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: titleStyle),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: subtitleStyle),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}
