import 'package:material_ui/material_ui.dart';

import 'screens/club/club_screen.dart';
import 'screens/concierge/concierge_screen.dart';
import 'screens/garage/garage_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/profile_screen.dart';

/// The main frame of the app: 5 bottom tabs plus the SOS button.
///
/// Stateful because it remembers which tab is selected.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // Which tab is showing. 0 = Home, 1 = Garage, ... 4 = Profile.
  int _selectedIndex = 0;

  // The tab screens, in the same order as the NavigationBar destinations.
  static const List<Widget> _screens = [
    HomeScreen(),
    GarageScreen(),
    ClubScreen(),
    ConciergeScreen(),
    ProfileScreen(),
  ];

  void _onTabSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _onSosPressed() {
    // Phase 1a: just a message. Phase 7 adds press-and-hold + countdown.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('SOS pressed (coming in Phase 7)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack builds all 5 screens but only shows one.
      // The hidden ones keep their state (scroll position, typed text...).
      body: IndexedStack(index: _selectedIndex, children: _screens),
      floatingActionButton: FloatingActionButton(
        onPressed: _onSosPressed,
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        tooltip: 'SOS',
        child: const Text('SOS', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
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
