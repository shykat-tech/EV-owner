import 'package:material_ui/material_ui.dart';

import '../models/streak.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../utils/date_format.dart';

/// One day as a small circle:
/// - active: filled light blue with a flame
/// - pending (today, not logged): a light blue ring
/// - rest: a short dash (covered by the weekly rest day)
/// - missed: an empty dark circle
/// - future: a faint outline
class StreakDot extends StatelessWidget {
  const StreakDot({super.key, required this.status, this.size = 28});

  final StreakDayStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Widget? inner = switch (status) {
      StreakDayStatus.active => Icon(
        AppIcons.streakFill,
        size: size * 0.5,
        color: AppColors.onAccent,
      ),
      StreakDayStatus.rest => Container(
        width: size * 0.36,
        height: 2,
        color: AppColors.textSecondary,
      ),
      _ => null,
    };

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (status) {
          StreakDayStatus.active => AppColors.accentBlue,
          StreakDayStatus.rest ||
          StreakDayStatus.missed => AppColors.surfaceHighest,
          _ => null, // pending and future: only an outline
        },
        border: switch (status) {
          StreakDayStatus.pending => Border.all(
            color: AppColors.accentBlue,
            width: 1.5,
          ),
          StreakDayStatus.future => Border.all(
            color: AppColors.glassBorder,
            width: 0.6,
          ),
          _ => null,
        },
      ),
      child: inner,
    );
  }
}

/// Monday to Sunday: a weekday letter over each day's dot.
class StreakWeekStrip extends StatelessWidget {
  const StreakWeekStrip({super.key, required this.days});

  /// 7 days, Monday first (`streak.week`).
  final List<StreakDay> days;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      // spaceBetween: first and last dot at the edges, even gaps between.
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final day in days)
          Column(
            children: [
              Text(
                formatWeekdayShort(day.date).substring(0, 1),
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              StreakDot(status: day.status),
            ],
          ),
      ],
    );
  }
}

/// Several weeks as a calendar grid: one row per week, Monday first.
class StreakCalendar extends StatelessWidget {
  const StreakCalendar({super.key, required this.days});

  /// A multiple of 7 days, oldest first (`streak.lastWeeks(5)`).
  final List<StreakDay> days;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final weeks = days.length ~/ 7; // ~/ = whole-number division

    return Column(
      children: [
        // Weekday letters once, on top.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final day in days.take(7))
              SizedBox(
                width: 32,
                child: Text(
                  formatWeekdayShort(day.date).substring(0, 1),
                  textAlign: TextAlign.center,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var week = 0; week < weeks; week++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final day in days.skip(week * 7).take(7))
                  Tooltip(
                    message: formatDate(day.date),
                    child: SizedBox(
                      width: 32,
                      child: Center(child: StreakDot(status: day.status)),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
