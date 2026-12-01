import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/sos/sos_screen.dart';
import 'widgets/pill_nav_bar.dart';
import 'widgets/sos_button.dart';
import 'theme/app_icons.dart';

/// The main frame of the app: 5 bottom tabs plus the SOS button.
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
      icon: AppIcons.club,
      selectedIcon: AppIcons.clubFill,
      label: 'Club',
    ),
    PillNavItem(
      icon: AppIcons.concierge,
      selectedIcon: AppIcons.conciergeFill,
      label: 'Concierge',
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
      // Tabs and SOS in one row. Hold SOS 3 s → the countdown opens
      // over everything.
      bottomNavigationBar: PillNavBar(
        items: _tabs,
        currentIndex: navigationShell.currentIndex,
        onSelected: _onTabSelected,
        trailing: SosButton(onTriggered: () => context.push(SosScreen.path)),
      ),
    );
  }
}
