import 'package:flutter/material.dart';

import 'package:my_first_app/screens/get_started_screen.dart';
import 'package:my_first_app/screens/main_shell.dart';
import 'package:my_first_app/state/app_state.dart';

/// Punta sa MainShell (Home tab) at burahin lahat ng nakaraang screens.
void goHome(BuildContext context) {
  currentTab.value = 0;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const MainShell()),
    (route) => false,
  );
}

/// Balik sa Get Started screen (ginagamit pagkatapos mag-log out).
void goToGetStarted(BuildContext context) {
  currentTab.value = 0;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const GetStartedScreen()),
    (route) => false,
  );
}

/// Mag-log out: linisin ang cart at order history para hindi makita
/// ng susunod na user, tapos bumalik sa Get Started screen.
void logOut(BuildContext context) {
  session.logout();
  cart.clear();
  history.clear();
  goToGetStarted(context);
}
