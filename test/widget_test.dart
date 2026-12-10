// A basic smoke test: it checks that the app starts and shows the
// login screen's "Sign In" title from the active config.

import 'package:flutter_test/flutter_test.dart';

import 'package:dss_app/config/active_config.dart';
import 'package:dss_app/main.dart';

void main() {
  testWidgets('App starts and shows the login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const DssApp(signedIn: false));

    // The sign-in title from config should appear on screen.
    expect(find.text(activeConfig.login.signInTitle), findsWidgets);
  });
}
