import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config/active_config.dart';
import 'core/favourites_store.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/system_bars.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Draw the app edge to edge: our navy header runs up behind the status bar
  // (and the page runs down behind the gesture bar) instead of the phone
  // leaving a plain strip there. The system bars become see-through; each
  // screen sets its own icon colour.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(appSystemBars);

  // Load saved favourites before the app shows, so they appear right away.
  await FavouritesStore.instance.load();

  // If the user signed in before, sign them in again quietly (using the saved
  // refresh token) and go straight to the app.
  final signedIn = await restoreSession();
  runApp(DssApp(signedIn: signedIn));
}

/// The root of the app.
///
/// It picks the theme and text from [activeConfig], so the very same code
/// runs as Cocon DSS or Nasik DSS — only the active config changes.
class DssApp extends StatelessWidget {
  /// True when a saved login was restored, so we skip the login screen.
  final bool signedIn;

  const DssApp({super.key, required this.signedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: activeConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(activeConfig),
      darkTheme: buildDarkTheme(activeConfig),
      themeMode: ThemeMode.light,
      home: signedIn ? const MainShell() : const LoginScreen(),
    );
  }
}
