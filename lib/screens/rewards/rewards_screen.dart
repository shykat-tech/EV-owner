import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/club_badge.dart';
import '../../providers/badges_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/streak_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/number_format.dart';
import '../../widgets/badge_medal.dart';
import '../../widgets/motion.dart';
import '../../widgets/odometer_sheet.dart';
import '../../widgets/section_label.dart';
import '../../widgets/streak_views.dart';
import 'streak_screen.dart';

/// The Rewards tab: the next badge, km and years, every medal (earned and
/// locked) and the partner rewards that come with them.
class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  static const path = '/rewards';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    if (owner == null) return const SizedBox.shrink();

    final badges = ref.watch(badgesProvider);
    final next = ref.watch(nextBadgeProvider);
    final km = ref.watch(drivenKmProvider);
    final distance = [
      for (final b in badges)
        if (b.badge.kind == BadgeKind.distance) b,
    ];
    final years = [
      for (final b in badges)
        if (b.badge.kind == BadgeKind.years) b,
    ];
    final streakBadges = [
      for (final b in badges)
        if (b.badge.kind == BadgeKind.streak) b,
    ];
    final withRewards = [
      for (final b in badges)
        if (b.badge.reward != null) b,
    ];
    // Whole years with the car: the first year badge's `current` is the
    // years as a fraction (1.7), floor() → 1.
    final fullYears = years.isEmpty ? 0 : years.first.current.floor();

    return Scaffold(
      appBar: AppBar(title: const Text('Rewards')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          const _StreakCard(),
          const SizedBox(height: AppSpacing.md),
          if (next != null) _NextUp(next: next),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _StatTile(value: formatNumber(km), unit: 'km driven'),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatTile(
                  value: '$fullYears',
                  unit: fullYears == 1
                      ? 'year with your ${owner.car.model}'
                      : 'years with your ${owner.car.model}',
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.push('/profile/car'),
              child: const Text('Update odometer'),
            ),
          ),
          const SectionLabel('Distance'),
          _MedalGrid(badges: distance),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Years with your car'),
          _MedalGrid(badges: years),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Streak'),
          _MedalGrid(badges: streakBadges),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Your rewards'),
          for (final badge in withRewards) _RewardRow(progress: badge),
        ]),
      ),
    );
  }
}

/// The daily streak: the number, the best, this week's dots, and
/// "Log today" until today counts. Tap → the Streak screen.
class _StreakCard extends ConsumerWidget {
  const _StreakCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider);
    final textTheme = Theme.of(context).textTheme;

    return Pressable(
      onTap: () => context.go(StreakScreen.path),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: ShapeDecoration(
          color: AppColors.surfaceHigh,
          shape: AppShapes.continuous(AppRadius.lg),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${streak.current}',
                  style: textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w400,
                    height: 1,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('day streak', style: textTheme.titleSmall),
                      Text(
                        'Best ${streak.best}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (streak.todayDone)
                  Row(
                    children: [
                      const Icon(
                        AppIcons.check,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Today',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  )
                else
                  FilledButton(
                    onPressed: () =>
                        showOdometerSheet(context, title: 'Log today’s drive'),
                    child: const Text('Log today'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            StreakWeekStrip(days: streak.week),
          ],
        ),
      ),
    );
  }
}

/// The badge to chase next, large, with its progress line.
class _NextUp extends StatelessWidget {
  const _NextUp({required this.next});

  final BadgeProgress next;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Pressable(
      onTap: () => context.go('$_detailsBase/${next.badge.id}'),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.md),
          BadgeMedal(
            badge: next.badge,
            unlocked: false,
            progress: next.progress,
            size: 148,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'NEXT UP',
            style: textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(next.badge.title, style: textTheme.headlineMedium),
          Text(
            next.describe(),
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

const _detailsBase = '${RewardsScreen.path}/badge';

/// A big number and what it counts, on a plain tile.
class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.unit});

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: ShapeDecoration(
        color: AppColors.surfaceHigh,
        shape: AppShapes.continuous(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w400,
            ),
          ),
          Text(
            unit,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Medals in rows of three: medal, title, and earned date or what's left.
class _MedalGrid extends StatelessWidget {
  const _MedalGrid({required this.badges});

  final List<BadgeProgress> badges;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    // GridView inside a ListView: shrinkWrap (only as tall as its
    // content) and no scrolling of its own (the page scrolls).
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.sm,
      childAspectRatio: 0.62, // taller than wide: medal + two lines
      children: [
        for (final badge in badges)
          Pressable(
            onTap: () => context.go('$_detailsBase/${badge.badge.id}'),
            child: Column(
              children: [
                BadgeMedal(
                  badge: badge.badge,
                  unlocked: badge.isUnlocked,
                  progress: badge.progress,
                  size: 80,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  badge.badge.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: badge.isUnlocked ? null : colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  badge.describe(),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One partner reward: ready to use (opens the QR) or still locked.
class _RewardRow extends StatelessWidget {
  const _RewardRow({required this.progress});

  final BadgeProgress progress;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reward = progress.badge.reward!;
    final ready = progress.isUnlocked;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Pressable(
        onTap: () => context.go(
          ready
              ? '$_detailsBase/${progress.badge.id}/pass'
              : '$_detailsBase/${progress.badge.id}',
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: ShapeDecoration(
            color: AppColors.surfaceHigh,
            shape: AppShapes.continuous(AppRadius.lg),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ready ? AppColors.accent : AppColors.surfaceHighest,
                ),
                child: Icon(
                  ready ? AppIcons.gift : AppIcons.lock,
                  size: 20,
                  color: ready ? AppColors.onAccent : AppColors.textTertiary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reward.offer,
                      style: textTheme.titleSmall?.copyWith(
                        color: ready ? null : AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      ready
                          ? '${reward.partnerName} · Ready to use'
                          : '${reward.partnerName} · ${progress.badge.title}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                ready ? AppIcons.qrCode : AppIcons.chevronRight,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
