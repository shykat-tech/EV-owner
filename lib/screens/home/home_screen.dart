import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/club_data.dart';
import '../../models/owner.dart';
import '../../models/charging_session.dart';
import '../../providers/badges_provider.dart';
import '../../providers/charging_estimate_provider.dart';
import '../../providers/charging_provider.dart';
import '../../utils/number_format.dart';
import '../../providers/concierge_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/streak_provider.dart';
import '../../providers/trips_provider.dart';
import '../garage/live_trip_screen.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../widgets/glass_icon_button.dart';
import '../../widgets/badge_medal.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/motion.dart';
import 'event_cards.dart';
import 'gauge_cards.dart';
import 'hero_car_card.dart';

/// Home tab (Shykat's redesign, Dec 2026): greeting header, the hero car
/// card (status chip, highlights, the car on a glowing platform), the
/// gauge row (Driven, This month, Charging price, Document), "Coming up"
/// event cards in one swipeable row, Rewards, and the Concierge last.
/// Subtle ambient loops (glows, a light sweep) via [AmbientLoop].
///
/// Only our own data: no access to the car's systems (no battery, range
/// or temperature), see CLAUDE.md.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    // The router only shows Home after onboarding, so owner is set.
    if (owner == null) return const SizedBox.shrink();

    final events = ClubData.upcomingEvents();

    // Light status-bar icons (clock, battery), since the page is dark.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            bottom: AppSpacing.bottomClearance,
          ),
          children: staggered([
            _Header(owner: owner),
            const SizedBox(height: AppSpacing.lg),
            HeroCarCard(owner: owner),
            const SizedBox(height: AppSpacing.md),
            // Start a trip (or back to the one recording), right above
            // the gauges.
            const _StartTripButton(),
            const SizedBox(height: AppSpacing.md),
            const GaugeRow(),
            // "Plugged in at home?": only when there's driving to log.
            const _HomeChargeCard(),
            // "If any event comes, show it on the homepage."
            if (events.isNotEmpty) ...[
              _SectionHeader(
                title: 'Coming up',
                action: 'See all',
                onAction: () => context.go('/home/club'),
              ),
              ComingUpRow(events: events.take(5).toList()),
            ],
            _SectionHeader(
              title: 'Rewards',
              action: 'See all',
              onAction: () => context.go('/rewards'),
            ),
            const _RewardsCard(),
            const _SectionHeader(title: 'Concierge'),
            const _ConciergeCard(),
          ]),
        ),
      ),
    );
  }
}

/// Avatar (opens Profile) with the greeting and name beside it on the
/// left, notifications on the right.
///
/// Stateful only for the greeting: a [Timer] switches "Good morning" to
/// "Good afternoon" at 12:00 (and so on) if the app stays open.
class _Header extends StatefulWidget {
  const _Header({required this.owner});

  final Owner owner;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  Timer? _timer;
  String _greeting = greetingFor(DateTime.now());

  @override
  void initState() {
    super.initState();
    _scheduleNextGreeting();
  }

  /// One timer that fires exactly when the greeting changes (no polling),
  /// then plans the next one.
  void _scheduleNextGreeting() {
    final now = DateTime.now();
    _timer = Timer(nextGreetingChange(now).difference(now), () {
      setState(() => _greeting = greetingFor(DateTime.now()));
      _scheduleNextGreeting();
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // like a useEffect cleanup
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.owner;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          // Avatar + greeting are one tap target: the whole group opens
          // Profile (push: Back returns here).
          Expanded(
            child: Tooltip(
              message: 'Profile',
              child: Pressable(
                onTap: () => context.push('/profile'),
                child: Row(
                  children: [
                    MemberAvatar(name: owner.name, photoPath: owner.photoPath),
                    const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _greeting,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            owner.firstName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          const _StreakPill(),
          const SizedBox(width: AppSpacing.sm),
          GlassIconButton(
            icon: AppIcons.bell,
            tooltip: 'Notifications',
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

/// The daily streak as a small capsule: a flame and the number. Dimmed
/// until today is logged, bright once it is. Opens the Streak screen.
class _StreakPill extends ConsumerWidget {
  const _StreakPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider);
    final colour = streak.todayDone
        ? AppColors.textPrimary
        : AppColors.textSecondary;

    return Tooltip(
      message: 'Streak',
      child: Semantics(
        button: true,
        label:
            '${streak.current}-day streak'
            '${streak.todayDone ? '' : ', today not logged yet'}',
        excludeSemantics: true,
        child: Pressable(
          onTap: () => context.go('/rewards/streak'),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: ShapeDecoration(
              color: AppColors.surfaceHigh,
              shape: const StadiumBorder(), // capsule
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The flame in colour: amber → orange, painted through a
                // gradient (ShaderMask). A bit dim until today counts.
                Opacity(
                  opacity: streak.todayDone ? 1 : 0.6,
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.flameTop, AppColors.flameBottom],
                    ).createShader(bounds),
                    child: const Icon(AppIcons.streakFill, size: 16),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '${streak.current}',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: colour),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- Lower sections ---------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: textTheme.titleMedium)),
          if (label != null)
            TextButton(onPressed: onAction, child: Text(label)),
        ],
      ),
    );
  }
}

/// A borderless card surface used by the lower sections.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: AppShapes.frostedCard(AppRadius.lg - 4),
          child: child,
        ),
      ),
    );
  }
}

/// "Start a trip": a full-width white capsule. While a trip is recording
/// it turns into "Trip in progress · 3.2 km" and opens the live trip.
class _StartTripButton extends ConsumerWidget {
  const _StartTripButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(liveTripProvider);

    Future<void> start() async {
      HapticFeedback.mediumImpact();
      final started = await ref.read(liveTripProvider.notifier).start();
      if (!context.mounted) return;
      if (started) {
        context.go(LiveTripScreen.path);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Turn on location and allow EV Club to record trips.',
            ),
          ),
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: SizedBox(
        width: double.infinity,
        child: live == null
            ? FilledButton.icon(
                onPressed: start,
                icon: const Icon(AppIcons.play),
                label: const Text('Start a trip'),
              )
            : FilledButton.icon(
                onPressed: () => context.go(LiveTripScreen.path),
                icon: const Icon(AppIcons.navigation),
                label: Text('Trip in progress · ${formatKm(live.distanceKm)}'),
              ),
      ),
    );
  }
}

/// "Plugged in at home?": after driving, offers to log a home charge in
/// one tap, pre-filled from the km since the last charge. Hidden when
/// there's nothing to ask (see homeChargeSuggestionProvider).
class _HomeChargeCard extends ConsumerWidget {
  const _HomeChargeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestion = ref.watch(homeChargeSuggestionProvider);
    if (suggestion == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;

    Future<void> logIt() async {
      final now = DateTime.now();
      await ref
          .read(chargingProvider.notifier)
          .add(
            ChargingSession(
              id: now.microsecondsSinceEpoch.toString(),
              date: now,
              stationName: suggestion.type.label,
              kWh: suggestion.kWh,
              costBdt: suggestion.costBdt,
              type: suggestion.type,
            ),
          );
      HapticFeedback.lightImpact();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.accentBlue.withValues(alpha: 0.14),
              AppColors.accentBlue.withValues(alpha: 0.04),
            ],
          ),
          shape: AppShapes.continuous(
            AppRadius.lg,
            side: BorderSide(
              color: AppColors.accentBlue.withValues(alpha: 0.35),
              width: 0.8,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  suggestion.type.icon,
                  size: 18,
                  color: AppColors.accentBlue,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    suggestion.type == ChargeType.home
                        ? 'Plugged in at home?'
                        : 'Charged with your portable charger?',
                    style: textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'You drove ~${formatNumber(suggestion.kmSince)} km since your '
              'last charge. Log ~${formatKwh(suggestion.kWh)} '
              '(~${formatTaka(suggestion.costBdt)})?',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            // Wrap: the buttons move to two lines if they don't fit.
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                FilledButton(
                  onPressed: logIt,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  child: const Text('Yes, log it'),
                ),
                TextButton(
                  onPressed: () => ref
                      .read(homeNudgeDismissedProvider.notifier)
                      .dismissToday(),
                  child: const Text('Not now'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Need anything?": opens the concierge (no longer a tab).
class _ConciergeCard extends StatelessWidget {
  const _ConciergeCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _Card(
      onTap: () => context.go('/home/concierge'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceHighest,
              shape: BoxShape.circle,
            ),
            child: const Icon(AppIcons.concierge, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Need anything?', style: textTheme.titleSmall),
                Text(
                  'Ask ${ConciergeNotifier.agentName}: charging, service, '
                  'tow, paperwork',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            AppIcons.chevronRight,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

/// Rewards: the badge to chase next, with its progress, and how many
/// are earned. Opens the Rewards screen.
class _RewardsCard extends ConsumerWidget {
  const _RewardsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final next = ref.watch(nextBadgeProvider);
    final earned = ref.watch(earnedBadgesProvider);
    // Show the next badge; if everything is earned, the latest one.
    final shown = next ?? earned.firstOrNull;
    if (shown == null) return const SizedBox.shrink();

    return _Card(
      onTap: () => context.go('/rewards'),
      child: Row(
        children: [
          BadgeMedal(
            badge: shown.badge,
            unlocked: shown.isUnlocked,
            progress: shown.progress,
            size: 64,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  next == null
                      ? 'Every badge earned'
                      : 'Next: ${shown.badge.title}',
                  style: textTheme.titleSmall,
                ),
                Text(
                  next == null
                      ? shown.badge.title
                      : '${shown.describe()} · ${earned.length} earned',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (next != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: shown.progress,
                      minHeight: 3,
                      color: AppColors.accentBlue,
                      backgroundColor: AppColors.surfaceHighest,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(
            AppIcons.chevronRight,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
