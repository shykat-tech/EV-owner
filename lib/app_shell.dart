import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'models/club_badge.dart';
import 'models/streak.dart';
import 'providers/badges_provider.dart';
import 'providers/streak_provider.dart';
import 'services/notification_service.dart';
import 'screens/rewards/badge_unlocked_screen.dart';
import 'widgets/pill_nav_bar.dart';
import 'theme/app_icons.dart';

/// The main frame of the app: 3 bottom tabs (Home, Garage, Rewards).
/// Profile opens from the avatar on Home.
///
/// go_router builds this and passes in [navigationShell], which knows
/// the current tab and shows that tab's screen.
///
/// It also watches for newly unlocked badges (after a trip, an odometer
/// update or an anniversary) and opens the celebration, wherever you are.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  StatefulNavigationShell get navigationShell => widget.navigationShell;

  @override
  void initState() {
    super.initState();
    // listenManual: like ref.listen, but set up once here (not on every
    // build). fireImmediately: also check right now, at app start (an
    // anniversary may have passed while the app was closed).
    ref.listenManual<List<BadgeProgress>>(
      newBadgesProvider,
      (previous, next) => _celebrateSoon(),
      fireImmediately: true,
    );
    // Keep the 8 PM streak reminder in step with the streak.
    ref.listenManual<Streak>(
      streakProvider,
      (previous, next) => _syncStreakReminder(next),
      fireImmediately: true,
    );
  }

  /// A reminder only matters with a streak of 2+ days to protect.
  void _syncStreakReminder(Streak streak) {
    final notifications = ref.read(notificationServiceProvider);
    if (streak.current >= 2) {
      notifications.scheduleStreakReminder(
        streak.current,
        todayDone: streak.todayDone,
      );
    } else {
      notifications.cancelStreakReminder();
    }
  }

  /// Opens the celebration after this frame: changing providers or
  /// navigating in the middle of a build isn't allowed.
  void _celebrateSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final fresh = ref.read(newBadgesProvider);
      if (fresh.isEmpty) return; // already handled
      // Mark them all as seen first, so this never fires twice.
      ref.read(seenBadgesProvider.notifier).markSeen([
        for (final b in fresh) b.badge.id,
      ]);
      // Several at once (a big odometer jump)? Celebrate the biggest one.
      final top = fresh.reduce(
        (a, b) => a.badge.threshold >= b.badge.threshold ? a : b,
      );
      context.push(
        BadgeUnlockedScreen.location(top.badge.id, more: fresh.length - 1),
      );
    });
  }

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
      icon: AppIcons.badge,
      selectedIcon: AppIcons.badgeFill,
      label: 'Rewards',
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
      // Three tabs: Home, Garage, Rewards. (SOS lives on Profile.)
      bottomNavigationBar: PillNavBar(
        items: _tabs,
        currentIndex: navigationShell.currentIndex,
        onSelected: _onTabSelected,
      ),
    );
  }
}
