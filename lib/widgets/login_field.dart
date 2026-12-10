import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';

/// A clean input field for the light login sheet.
///
/// A small label sits above a soft box with a leading icon. When the field has
/// focus the border turns brand blue and a faint glow appears.
class LoginField extends StatefulWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing; // e.g. the show / hide password button

  const LoginField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.onSubmitted,
    this.trailing,
  });

  @override
  State<LoginField> createState() => _LoginFieldState();
}

class _LoginFieldState extends State<LoginField> {
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: AppTextStyles.label.copyWith(
            color: AppColors.brandInk,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.9,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.only(left: 14, right: 6),
          decoration: BoxDecoration(
            color: _focused ? Colors.white : AppColors.brandCanvas,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _focused ? AppColors.brandBlue : AppColors.brandLine,
              width: _focused ? 1.6 : 1,
            ),
            boxShadow: _focused
                ? [
                    BoxShadow(
                      color: AppColors.brandBlue.withValues(alpha: 0.14),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 19,
                color: _focused ? AppColors.brandBlue : AppColors.brandInkSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  obscureText: widget.obscureText,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  onSubmitted: widget.onSubmitted,
                  cursorColor: AppColors.brandBlue,
                  style: AppTextStyles.bodyLarge
                      .copyWith(color: AppColors.brandNavy),
                  decoration: InputDecoration(
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 17),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: widget.hint,
                    hintStyle: AppTextStyles.body.copyWith(
                      color: AppColors.brandInkSoft.withValues(alpha: 0.65),
                    ),
                  ),
                ),
              ),
              ?widget.trailing,
            ],
          ),
        ),
      ],
    );
  }
}
