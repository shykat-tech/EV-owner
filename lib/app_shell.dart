import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The main frame of the app: 5 bottom tabs plus the SOS button.
///
/// go_router builds this and passes in [navigationShell], which knows
/// the current tab and shows that tab's screen. So this widget no longer
/// needs its own state: it is stateless now.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTabSelected(int index) {
    navigationShell.goBranch(
      index,
      // Tapping the tab you're already on goes back to that tab's first screen.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _onSosPressed(BuildContext context) {
    // Phase 1: just a message. Phase 7 adds press-and-hold + countdown.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('SOS pressed (coming in Phase 7)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The current tab's screen. Hidden tabs keep their state
      // (go_router uses an IndexedStack inside, like Phase 1a did).
      body: navigationShell,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _onSosPressed(context),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        tooltip: 'SOS',
        child: const Text('SOS', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onTabSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.garage_outlined),
            selectedIcon: Icon(Icons.garage),
            label: 'Garage',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Club',
          ),
          NavigationDestination(
            icon: Icon(Icons.support_agent_outlined),
            selectedIcon: Icon(Icons.support_agent),
            label: 'Concierge',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
