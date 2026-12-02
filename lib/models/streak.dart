import '../utils/date_format.dart';

/// How one calendar day looks in the streak.
enum StreakDayStatus {
  active, // a trip, a charge or a logged drive
  rest, // missed, but covered by the weekly rest day (streak lives on)
  missed, // missed, outside a streak (or it broke the streak)
  pending, // today, not logged yet
  future, // later this week
}

/// One day for the week strip or the calendar.
class StreakDay {
  const StreakDay(this.date, this.status);

  final DateTime date; // midnight, local time
  final StreakDayStatus status;
}

/// The owner's streak, calculated from their active days.
///
/// Rules: a day counts when you record a trip, log a charge or log your
/// drive (odometer). One rest day per 7 days is free; a second miss
/// within 7 days ends the streak. Today never breaks it: you have until
/// midnight.
class Streak {
  const Streak({
    required this.today,
    required this.current,
    required this.best,
    required this.activeDays,
    required this.restDays,
    required this.reachedOn,
  });

  /// Today's date (midnight): the streak was calculated for this day.
  final DateTime today;

  /// Active days in the current streak (0 = no streak).
  final int current;

  /// The longest streak ever, in active days.
  final int best;

  /// Every active day, as midnight dates.
  final Set<DateTime> activeDays;

  /// Missed days that were covered by the weekly rest day.
  final Set<DateTime> restDays;

  /// Streak milestone (7, 30…) → the day it was first reached.
  final Map<int, DateTime> reachedOn;

  bool get todayDone => activeDays.contains(today);

  StreakDayStatus statusOf(DateTime day) {
    final date = dateOnly(day);
    if (date.isAfter(today)) return StreakDayStatus.future;
    if (activeDays.contains(date)) return StreakDayStatus.active;
    if (date == today) return StreakDayStatus.pending;
    if (restDays.contains(date)) return StreakDayStatus.rest;
    return StreakDayStatus.missed;
  }

  /// This week, Monday to Sunday.
  List<StreakDay> get week => lastWeeks(1);

  /// The last [weeks] weeks, Monday to Sunday, oldest first: rows of 7
  /// for the calendar (always ends with this week's Sunday).
  List<StreakDay> lastWeeks(int weeks) {
    // weekday: Monday = 1 … Sunday = 7.
    final monday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1) - 7 * (weeks - 1),
    );
    return [
      for (var i = 0; i < 7 * weeks; i++)
        // DateTime(y, m, d + i) rolls over months and years for us.
        _day(DateTime(monday.year, monday.month, monday.day + i)),
    ];
  }

  StreakDay _day(DateTime date) => StreakDay(date, statusOf(date));
}
