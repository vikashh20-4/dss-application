import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/system_bars.dart';
import '../core/theme/app_text_styles.dart';
import '../services/auth_service.dart';
import '../widgets/brand_hero_art.dart';
import '../widgets/login_field.dart';
import '../widgets/navbar_lockup.dart';
import 'main_shell.dart';

/// The login screen.
///
/// Phones: a navy hero with flowing terrain lines, and a light sheet holding
/// the form that rises over it. Wide screens (web): hero on the left, form on
/// the right. The colours follow the FAMS website; all text comes from config.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _loading = false;
  String? _errorMessage;

  /// Screens at least this wide get the two-panel layout.
  static const double _wideBreakpoint = 900;

  /// How far the form sheet rises over the hero on phones.
  static const double _sheetOverlap = 28;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Called when the user taps "Sign In" (or presses done on the keyboard).
  Future<void> _onSignIn() async {
    if (_loading) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Please enter your email and password.');
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final result = await login(email: email, password: password);

    if (!mounted) return;
    setState(() => _loading = false);

    if (result.ok) {
      _goToApp(); // the token is stored by auth_service.login on success
    } else {
      setState(() => _errorMessage = result.error);
    }
  }

  void _goToApp() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = activeConfig;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The top of the screen is dark navy, so use light status-bar icons.
      value: appSystemBars,
      child: Scaffold(
        backgroundColor: AppColors.brandCanvas,
        body: LayoutBuilder(
          builder: (context, c) {
            return c.maxWidth >= _wideBreakpoint
                ? _wideLayout(config, c)
                : _phoneLayout(config, c);
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Layouts
  // ---------------------------------------------------------------------------

  /// Phone: hero on top, the form sheet rises over its lower edge and scrolls.
  Widget _phoneLayout(AppConfig config, BoxConstraints c) {
    final topInset = MediaQuery.of(context).padding.top;
    // Taller than before: the headline is the full system name.
    final heroHeight = (c.maxHeight * 0.41).clamp(310.0, 390.0) + topInset;
    final sheetTop = heroHeight - _sheetOverlap;

    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: heroHeight,
          child: _hero(config, wide: false, topInset: topInset),
        ),
        Positioned.fill(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(top: sheetTop),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight - sheetTop),
              child: _phoneSheet(config),
            ),
          ),
        ),
      ],
    );
  }

  /// Wide screen: navy hero panel on the left, form card on the right.
  Widget _wideLayout(AppConfig config, BoxConstraints c) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 11, child: _hero(config, wide: true, topInset: 0)),
        Expanded(
          flex: 9,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.all(36),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.brandLine),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brandNavy.withValues(alpha: 0.08),
                        blurRadius: 40,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: _form(config),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Hero (navy panel with the artwork)
  // ---------------------------------------------------------------------------

  Widget _hero(AppConfig config,
      {required bool wide, required double topInset}) {
    final pad = wide ? 56.0 : 24.0;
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
          const Positioned.fill(child: BrandHeroArt()),
          Padding(
            padding: EdgeInsets.fromLTRB(
              pad,
              topInset + (wide ? 48 : 10),
              pad,
              wide ? 56 : _sheetOverlap + 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The same navbar lockup (logo, division, app name) as every
                // other page.
                const NavbarLockup(),
                const Spacer(),
                _headline(config.loginHeadline, wide: wide),
                if (wide) ...[
                  const SizedBox(height: 32),
                  _featureList(config.loginFeatures),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The system name as the hero headline. Anything in brackets, such as
  /// "(RTSF & RO DSS)", is picked out in sky blue.
  Widget _headline(String headline, {required bool wide}) {
    final base = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: wide ? 36 : 23,
      height: 1.24,
      fontWeight: wide ? FontWeight.w300 : FontWeight.w400,
      letterSpacing: wide ? -0.8 : -0.3,
      color: Colors.white,
    );
    final bracket = headline.indexOf('(');
    final children = bracket > 0
        ? [
            TextSpan(text: headline.substring(0, bracket)),
            TextSpan(
              text: headline.substring(bracket),
              style: base.copyWith(color: AppColors.brandSky),
            ),
          ]
        : [TextSpan(text: headline)];
    return Text.rich(
      TextSpan(style: base, children: children),
      maxLines: 6,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// Short feature list shown in the hero on wide screens.
  Widget _featureList(List<String> features) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final f in features)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 5,
                  width: 5,
                  decoration: const BoxDecoration(
                      color: AppColors.brandSky, shape: BoxShape.circle),
                ),
                const SizedBox(width: 12),
                Text(
                  f,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Form
  // ---------------------------------------------------------------------------

  /// The white sheet (rounded top) that holds the form on phones.
  Widget _phoneSheet(AppConfig config) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, 30, 24, 20 + bottomInset),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(_sheetOverlap)),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.14),
            blurRadius: 32,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: _form(config),
        ),
      ),
    );
  }

  Widget _form(AppConfig config) {
    // The form fades and rises into place the first time the screen opens.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 22 * (1 - v)), child: child),
      ),
      child: _formColumn(config),
    );
  }

  Widget _formColumn(AppConfig config) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          config.login.signInTitle,
          style: AppTextStyles.heading1.copyWith(
            color: AppColors.brandNavy,
            fontSize: 26,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          config.login.signInSubtitle,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.brandInk),
        ),
        const SizedBox(height: 26),
        LoginField(
          label: config.login.emailLabel,
          hint: config.login.emailHint,
          icon: Icons.mail_outline_rounded,
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 18),
        LoginField(
          label: config.login.passwordLabel,
          hint: config.login.passwordHint,
          icon: Icons.lock_outline_rounded,
          controller: _passwordController,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onSignIn(),
          trailing: IconButton(
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            tooltip: _obscurePassword
                ? config.login.showLabel
                : config.login.hideLabel,
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 20,
              color: AppColors.brandInkSoft,
            ),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          _errorBanner(_errorMessage!),
        ],
        const SizedBox(height: 26),
        _signInButton(config),
        const SizedBox(height: 28),
        _footer(config),
      ],
    );
  }

  Widget _errorBanner(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 18, color: AppColors.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  /// The deep-navy primary button with a soft shadow.
  Widget _signInButton(AppConfig config) {
    return SizedBox(
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.brandNavy, AppColors.brandNavyLift],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.brandNavy.withValues(alpha: _loading ? 0 : 0.3),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _loading ? null : _onSignIn,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white70,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _loading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.2, color: Colors.white),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(config.login.signInButton,
                        style: AppTextStyles.button.copyWith(fontSize: 16)),
                    const SizedBox(width: 10),
                    const Icon(Icons.arrow_forward_rounded, size: 19),
                  ],
                ),
        ),
      ),
    );
  }

  /// Credit + copyright, small and quiet.
  Widget _footer(AppConfig config) {
    return Column(
      children: [
        const Divider(height: 1, color: AppColors.brandLine),
        const SizedBox(height: 16),
        Text(
          config.login.poweredBy,
          style: AppTextStyles.label.copyWith(
            color: AppColors.brandInk,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          config.copyright,
          textAlign: TextAlign.center,
          style: AppTextStyles.label.copyWith(
            color: AppColors.brandInkSoft,
            fontSize: 11,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }
}
