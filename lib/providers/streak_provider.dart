import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/badge_catalog.dart';
import '../models/streak.dart';
import '../utils/date_format.dart';
import 'charging_provider.dart';
import 'storage_provider.dart';
import 'trips_provider.dart';

// --- The calculation (a plain function, easy to test) -----------------------

/// A second miss closer than this to the last one ends the streak.
const restDayWindow = 7;

/// Walks through the days from the first active one to today and works
/// out the current streak, the best one, which misses were rest days, and
/// when each of [milestones] (in days) was first reached.
Streak computeStreak(
  Set<DateTime> activeDays,
  DateTime now, {
  List<int> milestones = const [],
}) {
  final today = dateOnly(now);
  final active = {for (final day in activeDays) dateOnly(day)};
  final rest = <DateTime>{};
  final reached = <int, DateTime>{};
  var current = 0;
  var best = 0;

  if (active.isNotEmpty) {
    final first = active.reduce((a, b) => a.isBefore(b) ? a : b);
    // Today only counts once it's logged; until then it's "pending".
    final last = active.contains(today)
        ? today
        : DateTime(today.year, today.month, today.day - 1);

    DateTime? lastMiss; // the rest day in use
    DateTime? pendingRest; // a miss that becomes a rest day if we go on

    for (
      var day = first;
      !day.isAfter(last);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      if (active.contains(day)) {
        // Driving on after a miss: that miss was a rest day.
        if (pendingRest != null) rest.add(pendingRest);
        pendingRest = null;
        current++;
        if (current > best) best = current;
        for (final milestone in milestones) {
          if (current >= milestone) reached.putIfAbsent(milestone, () => day);
        }
      } else if (current > 0) {
        final tooSoon =
            lastMiss != null && _daysBetween(lastMiss, day) < restDayWindow;
        if (tooSoon) {
          // Second miss within a week: the streak ends here.
          current = 0;
          lastMiss = null;
          pendingRest = null;
        } else {
          lastMiss = day;
          pendingRest = day;
        }
      }
    }
    // Still going, and yesterday was a miss: it's today's rest day.
    if (current > 0 && pendingRest != null) rest.add(pendingRest);
  }

  return Streak(
    today: today,
    current: current,
    best: best,
    activeDays: active,
    restDays: rest,
    reachedOn: reached,
  );
}

/// Whole days from [a] to [b]. Counted in UTC, so a clock change can't
/// make a day 23 or 25 hours long.
int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

// --- Providers ----------------------------------------------------------------

/// Days the owner logged their drive (odometer). Saved on the phone.
/// Trips and charges are already saved elsewhere, so only these are kept.
final checkInsProvider = NotifierProvider<CheckInsNotifier, Set<DateTime>>(
  CheckInsNotifier.new,
);

class CheckInsNotifier extends Notifier<Set<DateTime>> {
  static const _storageKey = 'check_in_days';

  @override
  Set<DateTime> build() {
    final saved = ref
        .watch(sharedPreferencesProvider)
        .getStringList(_storageKey);
    return {for (final text in saved ?? const <String>[]) DateTime.parse(text)};
  }

  /// Marks the day of [when] as logged.
  Future<void> checkIn(DateTime when) => addAll({dateOnly(when)});

  /// Adds several days at once (the demo accounts' history).
  Future<void> addAll(Iterable<DateTime> days) async {
    state = {...state, for (final day in days) dateOnly(day)};
    await ref.read(sharedPreferencesProvider).setStringList(_storageKey, [
      for (final day in state) _key(day),
    ]);
  }

  Future<void> clear() async {
    state = {};
    await ref.read(sharedPreferencesProvider).remove(_storageKey);
  }

  /// '2026-12-02': the date part of the ISO text.
  String _key(DateTime day) => day.toIso8601String().substring(0, 10);
}

/// Every active day: a trip, a charge or a logged drive. Derived.
final activeDaysProvider = Provider<Set<DateTime>>((ref) {
  return {
    for (final trip in ref.watch(tripsProvider)) dateOnly(trip.startedAt),
    for (final session in ref.watch(chargingProvider)) dateOnly(session.date),
    ...ref.watch(checkInsProvider),
  };
});

/// The streak right now. Derived: changes when an active day is added.
final streakProvider = Provider<Streak>((ref) {
  return computeStreak(
    ref.watch(activeDaysProvider),
    DateTime.now(),
    milestones: [
      for (final badge in BadgeCatalog.streak) badge.threshold.toInt(),
    ],
  );
});
