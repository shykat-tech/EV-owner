import 'package:go_router/go_router.dart';

import 'app_shell.dart';
import 'screens/club/club_screen.dart';
import 'screens/concierge/concierge_screen.dart';
import 'screens/garage/documents_screen.dart';
import 'screens/garage/garage_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/profile_screen.dart';

/// Builds the app's router: every screen and its URL-like path.
///
/// A function (not a global variable) so each test can start
/// with a fresh router on the Home tab.
GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      // The shell: the frame with the 5 tabs + SOS around the current screen.
      // Each "branch" is one tab with its own back history.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/garage',
                builder: (context, state) => const GarageScreen(),
                // Child routes open on top of Garage, inside the tab.
                routes: [
                  GoRoute(
                    path: 'documents', // full path: /garage/documents
                    builder: (context, state) => const DocumentsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/club',
                builder: (context, state) => const ClubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/concierge',
                builder: (context, state) => const ConciergeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
