import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:ev_club/data/member_accounts.dart';
import 'package:ev_club/models/streak.dart';
import 'package:ev_club/providers/streak_provider.dart';
import 'package:ev_club/services/notification_service.dart';

/// "Today" in every test: Wednesday 2 Dec 2026.
final today = DateTime(2026, 12, 2);

/// The date [n] days before [today].
DateTime ago(int n) => DateTime(today.year, today.month, today.day - n);

/// Active on each of these "days ago".
Set<DateTime> activeAgo(Iterable<int> days) => {for (final d in days) ago(d)};

void main() {
  group('computeStreak', () {
    test('no activity: no streak', () {
      final streak = computeStreak({}, today);
      expect(streak.current, 0);
      expect(streak.best, 0);
    });

    test('days in a row count, and today pending does not break it', () {
      final streak = computeStreak(activeAgo([1, 2, 3, 4, 5]), today);
      expect(streak.current, 5);
      expect(streak.todayDone, isFalse);
      expect(streak.statusOf(today), StreakDayStatus.pending);
    });

    test('logging today adds one', () {
      final streak = computeStreak(activeAgo([0, 1, 2]), today);
      expect(streak.current, 3);
      expect(streak.todayDone, isTrue);
    });

    test('one missed day is a free rest day', () {
      // Missed 3 days ago, active around it.
      final streak = computeStreak(activeAgo([1, 2, 4, 5, 6]), today);
      expect(streak.current, 5);
      expect(streak.statusOf(ago(3)), StreakDayStatus.rest);
    });

    test('a second miss within a week ends the streak', () {
      // Misses 3 and 6 days ago: only 3 days apart.
      final streak = computeStreak(activeAgo([1, 2, 4, 5, 7, 8]), today);
      // 6 days ago was the rest day; 3 days ago ended the streak.
      // A new one started 2 days ago.
      expect(streak.current, 2);
      expect(streak.best, 4);
      expect(streak.statusOf(ago(6)), StreakDayStatus.rest);
      expect(streak.statusOf(ago(3)), StreakDayStatus.missed);
    });

    test('rest days a week apart are both fine', () {
      // Misses 4 and 11 days ago: 7 days apart.
      final days = activeAgo([
        for (var d = 1; d <= 14; d++)
          if (d != 4 && d != 11) d,
      ]);
      expect(computeStreak(days, today).current, 12);
    });

    test('yesterday missed: the streak lives on as a rest day', () {
      final streak = computeStreak(activeAgo([2, 3, 4]), today);
      expect(streak.current, 3);
      expect(streak.statusOf(ago(1)), StreakDayStatus.rest);
    });

    test('two days missed in a row: the streak is over', () {
      final streak = computeStreak(activeAgo([3, 4, 5]), today);
      expect(streak.current, 0);
      expect(streak.best, 3);
    });

    test('remembers the best streak and when milestones were reached', () {
      final days = activeAgo([
        for (var d = 30; d <= 40; d++) d, // an 11-day run
        1, 2, 3, // the current one
      ]);
      final streak = computeStreak(days, today, milestones: [7, 30]);
      expect(streak.current, 3);
      expect(streak.best, 11);
      expect(streak.reachedOn[7], ago(34)); // the 7th day of that run
      expect(streak.reachedOn.containsKey(30), isFalse);
    });

    test('the week strip runs Monday to Sunday', () {
      final week = computeStreak(activeAgo([0, 1]), today).week;
      expect(week, hasLength(7));
      expect(week.first.date, DateTime(2026, 11, 30)); // Monday
      expect(week[1].status, StreakDayStatus.active); // Tue = yesterday
      expect(week[2].status, StreakDayStatus.active); // Wed = today
      expect(week[3].status, StreakDayStatus.future);
    });
  });

  test('Demo: Rahim has a 12-day streak, best 21', () {
    final days = MemberAccounts.demoActiveDays('+8801712345678', today);
    final streak = computeStreak(days.toSet(), today);
    expect(streak.current, 12);
    expect(streak.best, 21);
    expect(streak.todayDone, isFalse);
  });

  group('Streak reminder time', () {
    // Right here, not in setUpAll: this line runs while the tests are
    // being declared, before any setUp.
    tz_data.initializeTimeZones();
    final dhaka = tz.getLocation('Asia/Dhaka');

    test('not logged, before 8 PM → tonight', () {
      final now = tz.TZDateTime(dhaka, 2026, 12, 2, 15);
      expect(
        NotificationService.streakReminderTime(now, todayDone: false),
        tz.TZDateTime(dhaka, 2026, 12, 2, 20),
      );
    });

    test('already logged, or past 8 PM → tomorrow night', () {
      final afternoon = tz.TZDateTime(dhaka, 2026, 12, 2, 15);
      final lateNight = tz.TZDateTime(dhaka, 2026, 12, 2, 22);
      final tomorrow = tz.TZDateTime(dhaka, 2026, 12, 3, 20);
      expect(
        NotificationService.streakReminderTime(afternoon, todayDone: true),
        tomorrow,
      );
      expect(
        NotificationService.streakReminderTime(lateNight, todayDone: false),
        tomorrow,
      );
    });
  });
}
