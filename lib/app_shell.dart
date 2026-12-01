import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/sos/sos_screen.dart';
import 'widgets/pill_nav_bar.dart';
import 'widgets/sos_button.dart';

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
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      label: 'Home',
    ),
    PillNavItem(
      icon: Icons.garage_outlined,
      selectedIcon: Icons.garage,
      label: 'Garage',
    ),
    PillNavItem(
      icon: Icons.groups_outlined,
      selectedIcon: Icons.groups,
      label: 'Club',
    ),
    PillNavItem(
      icon: Icons.support_agent_outlined,
      selectedIcon: Icons.support_agent,
      label: 'Concierge',
    ),
    PillNavItem(
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      label: 'Profile',
    ),
  ];

  void _onTabSelected(int index) {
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
      // Hold 3 s → the SOS countdown opens over everything.
      floatingActionButton: SosButton(
        onTriggered: () => context.push(SosScreen.path),
      ),
      bottomNavigationBar: PillNavBar(
        items: _tabs,
        currentIndex: navigationShell.currentIndex,
        onSelected: _onTabSelected,
      ),
    );
  }
}
