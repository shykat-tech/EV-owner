import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/badge_catalog.dart';
import '../models/car.dart';
import '../models/club_badge.dart';
import '../models/streak.dart';
import '../models/trip.dart';
import 'owner_provider.dart';
import 'storage_provider.dart';
import 'streak_provider.dart';
import 'trips_provider.dart';

// --- The calculation (plain functions, easy to test) ------------------------

/// Total km the car has driven: the last odometer reading, plus the trips
/// recorded AFTER that reading (earlier trips are already in the reading,
/// so they aren't counted twice). No reading: just the recorded trips.
double drivenKm(Car car, List<Trip> trips) {
  final reading = car.odometer;
  var km = reading?.km ?? 0;
  for (final trip in trips) {
    if (reading == null || trip.startedAt.isAfter(reading.readAt)) {
      km += trip.distanceKm;
    }
  }
  return km;
}

/// Every badge in [BadgeCatalog], with this owner's progress.
///
/// [today] is a parameter (not `DateTime.now()` inside) so tests can pick
/// the date.
List<BadgeProgress> computeBadges({
  required Car car,
  required DateTime joinedAt,
  required List<Trip> trips,
  required DateTime today,
  Streak? streak, // null: no streak data, streak badges stay locked
}) {
  final km = drivenKm(car, trips);
  // Years count from the car's delivery; unknown → from joining the club.
  final since = car.deliveredAt ?? joinedAt;
  final years = today.difference(since).inDays / 365.25;

  return [
    for (final badge in BadgeCatalog.distance)
      BadgeProgress(
        badge: badge,
        current: km,
        unlockedAt: _whenDriven(badge.threshold, car, trips),
      ),
    for (final badge in BadgeCatalog.years)
      _yearsProgress(badge, since, years, today),
    // Streaks: progress is the CURRENT streak (7 in a row), but once a
    // streak reached the milestone, the badge is yours for good.
    for (final badge in BadgeCatalog.streak)
      BadgeProgress(
        badge: badge,
        current: (streak?.current ?? 0).toDouble(),
        unlockedAt: streak?.reachedOn[badge.threshold.toInt()],
      ),
  ];
}

/// The year badge: unlocked on the anniversary (if it's not in the future).
BadgeProgress _yearsProgress(
  ClubBadge badge,
  DateTime since,
  double years,
  DateTime today,
) {
  final n = badge.threshold.toInt();
  final anniversary = DateTime(since.year + n, since.month, since.day);
  final reached = !anniversary.isAfter(today);
  return BadgeProgress(
    badge: badge,
    current: years,
    unlockedAt: reached ? anniversary : null,
    expectedAt: reached ? null : anniversary,
  );
}

/// When the car passed [targetKm], or null if it hasn't yet.
DateTime? _whenDriven(double targetKm, Car car, List<Trip> trips) {
  final reading = car.odometer;
  var km = 0.0;

  if (reading != null) {
    if (targetKm <= reading.km) {
      // It happened before the reading. We don't know the exact day, so we
      // estimate it, as if the km were driven evenly from delivery to the
      // reading: 430 of 860 km → halfway between those two dates.
      final start = car.deliveredAt;
      if (start == null || !start.isBefore(reading.readAt)) {
        return reading.readAt;
      }
      final span = reading.readAt.difference(start);
      return start.add(span * (targetKm / reading.km));
    }
    km = reading.km;
  }

  // Then trip by trip, oldest first, until the total passes the target.
  final later = [
    for (final trip in trips)
      if (reading == null || trip.startedAt.isAfter(reading.readAt)) trip,
  ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  for (final trip in later) {
    km += trip.distanceKm;
    if (km >= targetKm) return trip.endedAt;
  }
  return null; // not there yet
}

// --- Providers ----------------------------------------------------------------

/// Total km driven (odometer + trips after it). Used by Home and Rewards.
final drivenKmProvider = Provider<double>((ref) {
  final owner = ref.watch(ownerProvider);
  if (owner == null) return 0;
  return drivenKm(owner.car, ref.watch(tripsProvider));
});

/// All badges with progress. Derived: recalculates when the owner (car,
/// odometer) or the trips change. Nothing is saved.
final badgesProvider = Provider<List<BadgeProgress>>((ref) {
  final owner = ref.watch(ownerProvider);
  if (owner == null) return const [];
  return computeBadges(
    car: owner.car,
    joinedAt: owner.joinedAt,
    trips: ref.watch(tripsProvider),
    today: DateTime.now(),
    streak: ref.watch(streakProvider),
  );
});

/// The badge to chase next: the first locked distance badge (km is
/// something you can drive towards). Once every distance badge is earned,
/// the next year badge. Null when everything is unlocked.
final nextBadgeProvider = Provider<BadgeProgress?>((ref) {
  final locked = ref.watch(badgesProvider).where((b) => !b.isUnlocked);
  return locked.where((b) => b.badge.kind == BadgeKind.distance).firstOrNull ??
      locked.firstOrNull;
});

/// Earned badges, newest first.
final earnedBadgesProvider = Provider<List<BadgeProgress>>((ref) {
  return ref.watch(badgesProvider).where((b) => b.isUnlocked).toList()
    ..sort((a, b) => b.unlockedAt!.compareTo(a.unlockedAt!));
});

/// The ids of the badges whose unlock was already celebrated. Saved, so
/// each celebration plays only once. Null while nobody is signed in.
final seenBadgesProvider = NotifierProvider<SeenBadgesNotifier, Set<String>?>(
  SeenBadgesNotifier.new,
);

class SeenBadgesNotifier extends Notifier<Set<String>?> {
  static const _storageKey = 'seen_badges';

  @override
  Set<String>? build() {
    if (ref.watch(ownerProvider) == null) return null;
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs.getStringList(_storageKey);
    if (saved != null) return saved.toSet();

    // First time for this owner (just signed in): the badges they already
    // have count as seen. Otherwise Nadia would get 9 celebrations in a
    // row. Only badges earned from now on are celebrated.
    final earned = {
      for (final badge in ref.read(badgesProvider))
        if (badge.isUnlocked) badge.badge.id,
    };
    prefs.setStringList(_storageKey, earned.toList());
    return earned;
  }

  Future<void> markSeen(Iterable<String> ids) async {
    state = {...?state, ...ids}; // `...?`: spread, skipping null
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_storageKey, state!.toList());
  }

  /// Sign out: forget, so the next owner starts fresh.
  Future<void> clear() async {
    await ref.read(sharedPreferencesProvider).remove(_storageKey);
    ref.invalidateSelf(); // build() runs again
  }
}

/// Badges unlocked but not celebrated yet (usually empty).
final newBadgesProvider = Provider<List<BadgeProgress>>((ref) {
  final seen = ref.watch(seenBadgesProvider);
  if (seen == null) return const [];
  return [
    for (final badge in ref.watch(badgesProvider))
      if (badge.isUnlocked && !seen.contains(badge.badge.id)) badge,
  ];
});
