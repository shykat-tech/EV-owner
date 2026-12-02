import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/streak.dart';
import '../../providers/streak_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/motion.dart';
import '../../widgets/odometer_sheet.dart';
import '../../widgets/section_label.dart';
import '../../widgets/streak_views.dart';

/// Rewards → Streak: the current and best streak, the last 5 weeks as a
/// calendar, "Log today", and how it works.
class StreakScreen extends ConsumerWidget {
  const StreakScreen({super.key});

  static const path = '/rewards/streak';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Streak')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          Center(
            child: Text(
              '${streak.current}',
              style: textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.w300,
                height: 1,
              ),
            ),
          ),
          Text(
            'day streak', // "12-day streak": always singular in English
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Best: ${streak.best} ${streak.best == 1 ? 'day' : 'days'}',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _TodayStatus(streak: streak),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Last 5 weeks'),
          const SizedBox(height: AppSpacing.sm),
          StreakCalendar(days: streak.lastWeeks(5)),
          const SizedBox(height: AppSpacing.sm),
          const _Legend(),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('How it works'),
          const SizedBox(height: AppSpacing.sm),
          const _Rule(
            icon: AppIcons.streakFill,
            text:
                'A day counts when you record a trip, log a charge, or '
                'log today’s drive (your odometer).',
          ),
          const _Rule(
            icon: AppIcons.calendar,
            text:
                'One rest day a week is free: miss a single day and the '
                'streak lives on. Two misses within a week end it.',
          ),
          const _Rule(
            icon: AppIcons.bell,
            text:
                'With a streak of 2 days or more, we remind you at 8 PM '
                'if today isn’t logged yet.',
          ),
          const _Rule(
            icon: AppIcons.badge,
            text: 'Badges at 7, 30, 100 and 365 days, some with a reward.',
          ),
        ]),
      ),
    );
  }
}

/// "Today is logged" or the "Log today" button.
class _TodayStatus extends StatelessWidget {
  const _TodayStatus({required this.streak});

  final Streak streak;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (streak.todayDone) {
      return Text(
        'Today is logged. See you tomorrow.',
        textAlign: TextAlign.center,
        style: textTheme.bodyLarge,
      );
    }
    return Column(
      children: [
        Text(
          streak.current == 0
              ? 'Log today to start a streak.'
              : 'Log today to keep it going.',
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: () =>
              showOdometerSheet(context, title: 'Log today’s drive'),
          icon: const Icon(AppIcons.streakFill),
          label: const Text('Log today'),
        ),
      ],
    );
  }
}

/// What each dot means.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.textSecondary);
    Widget item(StreakDayStatus status, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StreakDot(status: status, size: 14),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: style),
      ],
    );

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      children: [
        item(StreakDayStatus.active, 'Active'),
        item(StreakDayStatus.rest, 'Rest day'),
        item(StreakDayStatus.pending, 'Today'),
        item(StreakDayStatus.missed, 'Missed'),
      ],
    );
  }
}

/// One line of "How it works": an icon and a sentence.
class _Rule extends StatelessWidget {
  const _Rule({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
