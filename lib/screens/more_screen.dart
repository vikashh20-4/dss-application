import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/more_models.dart';
import '../services/auth_service.dart';
import '../services/more_service.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/page_hero.dart';
import '../widgets/profile_identity_card.dart';
import '../widgets/section_header.dart';
import '../widgets/segmented_toggle.dart';
import '../widgets/settings_card.dart';
import 'login_screen.dart';

/// The profile page (the More tab): who you are, your preferences, the app
/// version, and Sign Out. Labels come from config; the content comes from the
/// more service (sample data until the backend has a profile service).
class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  final MoreData _data = sampleMore();
  late List<bool> _notif;
  bool _darkTheme = false; // Light selected by default (visual only for now)
  bool _signingOut = false;

  static const Color _indigo = Color(0xFF6366F1);

  @override
  void initState() {
    super.initState();
    _notif = _data.notifications.map((n) => n.enabled).toList();
  }

  // --- Sign out ---------------------------------------------------------------

  /// Asks first, then signs out and goes back to the login screen.
  Future<void> _confirmSignOut() async {
    final texts = activeConfig.more;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(texts.signOutConfirmTitle),
        content: Text(texts.signOutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(texts.cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              texts.signOutButton,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    setState(() => _signingOut = true);
    await logout(); // tells the backend and clears the saved token
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // --- Build ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final config = activeConfig;
    final texts = config.more;
    final p = _data.profile;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // The connected header; the avatar sits on its lower edge.
        PageHero(
          overlapDepth: ProfileIdentityCard.avatarRadius,
          overlap: FadeSlideIn(
            child: ProfileIdentityCard(
              name: p.name,
              organisation: config.agencyName,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 28, 16, 28),
          child: Column(
            children: [
              FadeSlideIn(
                delay: const Duration(milliseconds: 100),
                child: _section(texts.accountTitle, _accountCard(texts, p)),
              ),
              const SizedBox(height: 28),
              FadeSlideIn(
                delay: const Duration(milliseconds: 200),
                child: _section(texts.preferencesTitle, _preferencesCard(texts)),
              ),
              const SizedBox(height: 28),
              FadeSlideIn(
                delay: const Duration(milliseconds: 300),
                child: _section(texts.aboutTitle, _aboutCard(texts)),
              ),
              const SizedBox(height: 28),
              FadeSlideIn(
                delay: const Duration(milliseconds: 400),
                child: _signOutButton(texts),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _section(String title, Widget card) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title),
        const SizedBox(height: 14),
        card,
      ],
    );
  }

  // --- Account ------------------------------------------------------------------

  Widget _accountCard(MoreTexts texts, MoreProfile p) {
    return SettingsCard(
      children: [
        SettingsRow(
          icon: Icons.mail_outline_rounded,
          title: texts.emailLabel,
          subtitle: p.email,
          valueRow: true,
        ),
        SettingsRow(
          icon: Icons.badge_outlined,
          iconColor: AppColors.brandTeal,
          title: texts.employeeIdLabel,
          subtitle: p.employeeId,
          valueRow: true,
        ),
        SettingsRow(
          icon: Icons.location_on_outlined,
          iconColor: _indigo,
          title: texts.divisionLabel,
          subtitle: activeConfig.agencyDivision,
          valueRow: true,
        ),
      ],
    );
  }

  // --- Preferences ----------------------------------------------------------------

  Widget _preferencesCard(MoreTexts texts) {
    return SettingsCard(
      children: [
        for (var i = 0; i < _data.notifications.length; i++)
          SettingsRow(
            icon: _data.notifications[i].icon,
            title: _data.notifications[i].title,
            subtitle: _data.notifications[i].subtitle,
            trailing: _switch(i),
          ),
        SettingsRow(
          icon: Icons.contrast_rounded,
          iconColor: _indigo,
          title: texts.appearanceTitle,
          trailing: SegmentedToggle(
            labels: [texts.lightLabel, texts.darkLabel],
            selectedIndex: _darkTheme ? 1 : 0,
            onChanged: (i) => setState(() => _darkTheme = i == 1),
          ),
        ),
      ],
    );
  }

  Widget _switch(int index) {
    return Switch(
      value: _notif[index],
      onChanged: (v) => setState(() => _notif[index] = v),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.brandBlue
            : AppColors.brandLine,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    );
  }

  // --- About ------------------------------------------------------------------------

  Widget _aboutCard(MoreTexts texts) {
    return SettingsCard(
      children: [
        SettingsRow(
          icon: Icons.verified_rounded,
          iconColor: AppColors.brandTeal,
          title: texts.versionLabel,
          subtitle: _data.versionNote,
          trailing: _versionBadge(_data.version),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final item in _data.performance) _factChip(item)],
          ),
        ),
      ],
    );
  }

  Widget _versionBadge(String version) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.brandNavy, AppColors.brandNavyLift],
        ),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        version,
        style: AppTextStyles.label.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _factChip(PerfItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.brandCanvas,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(item.icon, size: 15, color: AppColors.brandBlue),
          const SizedBox(width: 7),
          Text(
            item.label,
            style: AppTextStyles.label.copyWith(
              color: AppColors.brandNavy,
              fontWeight: FontWeight.w600,
              fontSize: 12,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  // --- Sign out ---------------------------------------------------------------------

  Widget _signOutButton(MoreTexts texts) {
    final radius = BorderRadius.circular(18);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: _signingOut ? null : _confirmSignOut,
        child: SizedBox(
          height: 56,
          child: Center(
            child: _signingOut
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: AppColors.danger),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.logout_rounded,
                          size: 20, color: AppColors.danger),
                      const SizedBox(width: 10),
                      Text(
                        texts.signOutButton,
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.danger,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
