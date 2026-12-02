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
import 'screens/plan/plan_screen.dart';
import 'widgets/glass_capsule.dart';
import 'widgets/motion.dart';
import 'widgets/pill_nav_bar.dart';
import 'theme/app_icons.dart';
import 'theme/app_spacing.dart';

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
      // Three tabs: Home, Garage, Rewards, and the Plan button beside
      // them. (SOS lives on Profile.)
      bottomNavigationBar: PillNavBar(
        items: _tabs,
        currentIndex: navigationShell.currentIndex,
        onSelected: _onTabSelected,
        trailing: const _PlanButton(),
      ),
    );
  }
}

/// "Plan": the same glass as the tab bar, a directions arrow and the word.
/// Opens the trip planner full screen, over the tabs.
///
/// If the word doesn't fit (a narrow phone, or large text in the phone's
/// settings), it becomes a round icon-only button instead of overflowing.
class _PlanButton extends StatelessWidget {
  const _PlanButton();

  static const double _iconSize = 20;

  /// The width the button needs with its label: measured, not guessed,
  /// because the font size depends on the phone's text-size setting.
  double _fullWidth(BuildContext context, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: 'Plan', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return AppSpacing.md * 2 + _iconSize + AppSpacing.sm + width;
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall;

    return Tooltip(
      message: 'Plan a trip',
      child: Semantics(
        button: true,
        label: 'Plan a trip',
        excludeSemantics: true,
        child: Pressable(
          onTap: () {
            HapticFeedback.lightImpact();
            context.push(PlanScreen.path);
          },
          // LayoutBuilder: how much room is left beside the tab bar?
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showLabel =
                  constraints.maxWidth >= _fullWidth(context, style);
              return GlassCapsule(
                // Icon only → a circle (as wide as it is tall).
                width: showLabel ? null : PillNavBar.height,
                height: PillNavBar.height,
                padding: showLabel
                    ? const EdgeInsets.symmetric(horizontal: AppSpacing.md)
                    : EdgeInsets.zero,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(AppIcons.directions, size: _iconSize),
                    if (showLabel) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text('Plan', style: style),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
