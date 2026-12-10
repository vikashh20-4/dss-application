import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import 'navbar_lockup.dart';

/// The top navbar shared by every inside page (Alerts, Map, Stations, More).
///
/// It is the same on every page: a navy bar with the logo, division name and
/// app name, reaching up behind the status bar. The Home screen shows the same
/// [NavbarLockup] at the top of its hero, so the navbar looks identical there.
///
/// We use this simple header (instead of Scaffold's AppBar) because the inside
/// screens live inside the shell's single Scaffold — nesting Scaffolds caused
/// the screens to render blank.
class AppScreenHeader extends StatelessWidget {
  const AppScreenHeader({super.key});

  @override
  Widget build(BuildContext context) {
    // The shell does not add a top safe area; the navbar covers it itself.
    final topInset = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, topInset + 10, 16, 14),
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
      child: const NavbarLockup(),
    );
  }
}
