import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/pill_nav_bar.dart';
import 'theme/app_icons.dart';

/// The main frame of the app: 3 bottom tabs (Home, Garage, Profile).
///
/// go_router builds this and passes in [navigationShell], which knows
/// the current tab and shows that tab's screen.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  // The tabs, in the same order as the branches in router.dart.
  static const List<PillNavItem> _tabs = [
    PillNavItem(
      icon: AppIcons.home,
      selectedIcon: AppIcons.homeFill,
      label: 'Home',
    ),
    PillNavItem(
      icon: AppIcons.garage,
      selectedIcon: AppIcons.garageFill,
      label: 'Garage',
    ),
    PillNavItem(
      icon: AppIcons.profile,
      selectedIcon: AppIcons.profileFill,
      label: 'Profile',
    ),
  ];

  void _onTabSelected(int index) {
    if (index != navigationShell.currentIndex) HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      // Tapping the tab you're already on goes back to that tab's first screen.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Let screens draw *behind* the floating tab bar,
      // so the glass blur has something to blur.
      extendBody: true,
      body: navigationShell,
      // Three tabs: Home, Garage, Profile. (SOS lives on Profile.)
      bottomNavigationBar: PillNavBar(
        items: _tabs,
        currentIndex: navigationShell.currentIndex,
        onSelected: _onTabSelected,
      ),
    );
  }
}
