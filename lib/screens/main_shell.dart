import 'package:flutter/material.dart';

import 'package:my_first_app/screens/cart_screen.dart';
import 'package:my_first_app/screens/home_screen.dart';
import 'package:my_first_app/screens/menu_screen.dart';
import 'package:my_first_app/screens/profile_screen.dart';
import 'package:my_first_app/state/app_state.dart';
import 'package:my_first_app/widgets/cafe_bottom_nav.dart';

/// Ang main screen pagkatapos mag-login: may bottom navigation (Home, Menu, Cart, Profile).
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: currentTab,
      builder: (context, tab, _) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: tab,
            children: const [
              HomeScreen(),
              MenuScreen(),
              CartScreen(),
              ProfileScreen(),
            ],
          ),
        ),
        bottomNavigationBar: CafeBottomNav(
          currentIndex: tab,
          onTap: (i) => currentTab.value = i,
        ),
      ),
    );
  }
}
