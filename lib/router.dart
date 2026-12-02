import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'app_shell.dart';
import 'data/club_data.dart';
import 'providers/owner_provider.dart';
import 'screens/club/club_screen.dart';
import 'screens/club/event_details_screen.dart';
import 'screens/club/event_ticket_screen.dart';
import 'screens/club/privilege_details_screen.dart';
import 'screens/concierge/concierge_screen.dart';
import 'screens/concierge/request_chat_screen.dart';
import 'screens/garage/add_charging_session_screen.dart';
import 'screens/garage/add_document_screen.dart';
import 'screens/garage/charging_log_screen.dart';
import 'screens/garage/charging_map_screen.dart';
import 'screens/garage/documents_screen.dart';
import 'screens/garage/garage_screen.dart';
import 'screens/garage/live_trip_screen.dart';
import 'screens/garage/trip_summary_screen.dart';
import 'screens/garage/trips_screen.dart';
import 'screens/home/home_screen.dart';
import 'providers/sign_in_provider.dart';
import 'screens/onboarding/arrival_screen.dart';
import 'screens/onboarding/onboarding_shell.dart';
import 'screens/onboarding/otp_screen.dart';
import 'screens/onboarding/phone_screen.dart';
import 'screens/onboarding/welcome_screen.dart';
import 'data/badge_catalog.dart';
import 'screens/plan/plan_screen.dart';
import 'screens/plan/route_screen.dart';
import 'screens/profile/appearance_screen.dart';
import 'screens/profile/car_details_screen.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/profile/member_pass_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/rewards/badge_details_screen.dart';
import 'screens/rewards/badge_unlocked_screen.dart';
import 'screens/rewards/rewards_screen.dart';
import 'screens/rewards/streak_screen.dart';
import 'screens/sos/sos_screen.dart';
import 'widgets/fading_branches.dart';
import 'screens/splash/splash_screen.dart';

/// The app's router: every screen and its path, plus the rule that
/// sends people to sign-in until they've signed in.
final routerProvider = Provider<GoRouter>((ref) {
  // true once signed in. A ValueNotifier is a tiny listenable
  // value: go_router re-checks `redirect` every time it changes.
  final isOnboarded = ValueNotifier<bool>(ref.read(ownerProvider) != null);
  ref.listen(ownerProvider, (previous, next) {
    isOnboarded.value = next != null;
  });
  ref.onDispose(isOnboarded.dispose);

  // The app's top navigator (above the tab shell). Routes that set
  // `parentNavigatorKey: rootNavigatorKey` open over the tabs, full screen.
  final rootNavigatorKey = GlobalKey<NavigatorState>();

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: isOnboarded,
    // Runs before every navigation. Return a path to go there instead,
    // or null to allow the navigation.
    redirect: (context, state) {
      final path = state.matchedLocation;
      if (path == '/splash') return null; // splash decides by itself

      final inOnboarding = path.startsWith('/onboarding');
      if (!isOnboarded.value && !inOnboarding) return '/onboarding';
      if (isOnboarded.value && inOnboarding) return '/home';
      // The Code step and the arrival scene need the account found on the
      // Phone step (it's lost on a hot restart): start from Phone again.
      final needsAccount =
          path == '/onboarding/otp' || path == '/onboarding/arrival';
      if (needsAccount && ref.read(signInProvider) == null) {
        return '/onboarding/phone';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Sign-in: no tabs. Welcome → phone → code live in a ShellRoute:
      // OnboardingShell (the video) stays on screen and only the step in
      // front changes. The arrival scene leaves the shell
      // (parentNavigatorKey: root) for its own studio scene.
      ShellRoute(
        builder: (context, state, child) =>
            OnboardingShell(path: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/onboarding',
            pageBuilder: (context, state) =>
                _stepPage(state, const WelcomeScreen()),
            routes: [
              GoRoute(
                path: 'phone',
                pageBuilder: (context, state) =>
                    _stepPage(state, const PhoneScreen()),
              ),
              GoRoute(
                path: 'otp',
                pageBuilder: (context, state) =>
                    _stepPage(state, const OtpScreen()),
              ),
              GoRoute(
                path: 'arrival',
                parentNavigatorKey: rootNavigatorKey,
                pageBuilder: (context, state) =>
                    _scenePage(state, const ArrivalScreen()),
              ),
            ],
          ),
        ],
      ),

      // SOS countdown + Help: full screen, over everything (no tabs).
      // Opened with context.push, so closing it returns where you were.
      GoRoute(
        path: SosScreen.path,
        builder: (context, state) => const SosScreen(),
      ),

      // The trip planner: from the Plan button beside the tab bar,
      // pushed full screen over the tabs.
      GoRoute(
        path: PlanScreen.path,
        builder: (context, state) => const PlanScreen(),
        routes: [
          // /plan/route?to=coxs-bazar&battery=80 (query parameters, like
          // useSearchParams in React Router).
          GoRoute(
            path: 'route',
            builder: (context, state) => RouteScreen(
              request: (
                destinationId: state.uri.queryParameters['to'] ?? '',
                batteryPercent:
                    int.tryParse(state.uri.queryParameters['battery'] ?? '') ??
                    80,
              ),
            ),
          ),
        ],
      ),

      // Profile: no longer a tab. Opened from the avatar on Home with
      // context.push, full screen over the tabs (it's outside the shell),
      // so Back / edge-swipe returns to Home.
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
        routes: [
          GoRoute(
            path: 'car', // /profile/car: car details, odometer, plate
            builder: (context, state) => const CarDetailsScreen(),
          ),
          GoRoute(
            path: 'pass', // /profile/pass: member QR
            builder: (context, state) => const MemberPassScreen(),
          ),
          GoRoute(
            path: 'appearance', // /profile/appearance: colours, motion
            builder: (context, state) => const AppearanceScreen(),
          ),
          GoRoute(
            path: 'edit', // /profile/edit: photo, name, number
            builder: (context, state) => const EditProfileScreen(),
          ),
        ],
      ),

      // A badge just unlocked: full screen over everything, opened by
      // AppShell with context.push. ?more=2 → "+ 2 more badges".
      GoRoute(
        path: '/badge-unlocked/:badgeId',
        pageBuilder: (context, state) => _scenePage(
          state,
          BadgeUnlockedScreen(
            badgeId: state.pathParameters['badgeId']!,
            more: int.tryParse(state.uri.queryParameters['more'] ?? '') ?? 0,
          ),
        ),
      ),

      // The shell: the frame with the 3 tabs (Home, Garage, Rewards).
      // Each "branch" is one tab with its own back history.
      StatefulShellRoute(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        // Instead of .indexedStack (instant switch): our own container
        // that cross-fades between tabs.
        navigatorContainerBuilder: (context, navigationShell, children) {
          return FadingBranches(
            currentIndex: navigationShell.currentIndex,
            children: children,
          );
        },
        branches: [
          StatefulShellBranch(
            // Built at app start (hidden), so the first switch to this
            // tab is instant instead of building a screen mid-animation.
            preload: true,
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
                routes: [
                  // Club and Concierge open from Home (3 tabs: Home, Garage,
                  // Profile), so Back returns to Home.
                  GoRoute(
                    path: 'club', // /home/club: events + privileges
                    builder: (context, state) => const ClubScreen(),
                    routes: [
                      // `:eventId` is a path parameter: /home/club/event/sylhet-trip
                      // gives eventId = 'sylhet-trip' (like React Router's :id).
                      GoRoute(
                        path: 'event/:eventId',
                        builder: (context, state) => EventDetailsScreen(
                          eventId: state.pathParameters['eventId']!,
                        ),
                        routes: [
                          GoRoute(
                            path: 'ticket',
                            builder: (context, state) => EventTicketScreen(
                              eventId: state.pathParameters['eventId']!,
                            ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'privilege/:privilegeId',
                        builder: (context, state) => PrivilegeDetailsScreen(
                          privilegeId: state.pathParameters['privilegeId']!,
                        ),
                        routes: [
                          GoRoute(
                            path: 'pass',
                            builder: (context, state) {
                              final privilege = ClubData.privilegeById(
                                state.pathParameters['privilegeId']!,
                              );
                              return MemberPassScreen(
                                note: privilege == null
                                    ? null
                                    : 'Show this at ${privilege.partnerName}: '
                                          '${privilege.offer}.',
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'concierge', // /home/concierge
                    builder: (context, state) => const ConciergeScreen(),
                    routes: [
                      GoRoute(
                        path: 'request/:requestId',
                        // Full screen over the tabs: the chat needs the room
                        // (keyboard + message box), and Back returns to the tab.
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) => RequestChatScreen(
                          requestId: state.pathParameters['requestId']!,
                          // ?focus=1 → keyboard up (query parameter, like
                          // useSearchParams in React Router).
                          autofocus: state.uri.queryParameters['focus'] == '1',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            // Built at app start (hidden), so the first switch to this
            // tab is instant instead of building a screen mid-animation.
            preload: true,
            routes: [
              GoRoute(
                path: '/garage',
                builder: (context, state) => const GarageScreen(),
                // Child routes open on top of Garage, inside the tab.
                routes: [
                  GoRoute(
                    path: 'documents', // full path: /garage/documents
                    builder: (context, state) => const DocumentsScreen(),
                    routes: [
                      GoRoute(
                        path: 'add', // full path: /garage/documents/add
                        builder: (context, state) => const AddDocumentScreen(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'map', // full path: /garage/map
                    builder: (context, state) => const ChargingMapScreen(),
                  ),
                  GoRoute(
                    path: 'trips', // full path: /garage/trips
                    builder: (context, state) => const TripsScreen(),
                    routes: [
                      // 'live' must come before ':tripId', or "live"
                      // would be read as a trip id.
                      GoRoute(
                        path: 'live',
                        builder: (context, state) => const LiveTripScreen(),
                      ),
                      GoRoute(
                        path: ':tripId',
                        builder: (context, state) => TripSummaryScreen(
                          tripId: state.pathParameters['tripId']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'charging', // full path: /garage/charging
                    builder: (context, state) => const ChargingLogScreen(),
                    routes: [
                      GoRoute(
                        path: 'add', // full path: /garage/charging/add
                        builder: (context, state) =>
                            const AddChargingSessionScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            // Built at app start (hidden), so the first switch to this
            // tab is instant instead of building a screen mid-animation.
            preload: true,
            routes: [
              GoRoute(
                path: '/rewards', // the Rewards tab: badges + rewards
                builder: (context, state) => const RewardsScreen(),
                routes: [
                  GoRoute(
                    path: 'streak', // /rewards/streak
                    builder: (context, state) => const StreakScreen(),
                  ),
                  GoRoute(
                    path: 'badge/:badgeId',
                    builder: (context, state) => BadgeDetailsScreen(
                      badgeId: state.pathParameters['badgeId']!,
                    ),
                    routes: [
                      // The QR to show at the partner for this reward.
                      GoRoute(
                        path: 'pass',
                        builder: (context, state) {
                          final reward = BadgeCatalog.byId(
                            state.pathParameters['badgeId']!,
                          )?.reward;
                          return MemberPassScreen(
                            title: 'Reward',
                            note: reward == null
                                ? null
                                : 'Show this at ${reward.partnerName}: '
                                      '${reward.offer}.',
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// A form step over the onboarding video: the new card fades in and rises
/// a little while the old one fades out. The video behind doesn't move
/// with the page (it lives in OnboardingShell).
CustomTransitionPage<void> _stepPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 550),
    reverseTransitionDuration: const Duration(milliseconds: 400),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      // secondaryAnimation runs when a NEW page covers this one:
      // fade this one out.
      return FadeTransition(
        opacity: ReverseAnimation(secondaryAnimation),
        child: FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

/// A new scene (the arrival, a badge unlock): a slow fade, like a film cut
/// through black.
CustomTransitionPage<void> _scenePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 700),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
          child: child,
        ),
  );
}
