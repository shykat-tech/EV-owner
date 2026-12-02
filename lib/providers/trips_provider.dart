import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../models/trip.dart';
import 'location_provider.dart';
import 'storage_provider.dart';

/// All finished trips, newest first. Saved on the phone.
final tripsProvider = NotifierProvider<TripsNotifier, List<Trip>>(
  TripsNotifier.new,
);

/// Totals over all trips, as a record: `totals.km`, `totals.trips`.
/// Derived: recalculates whenever [tripsProvider] changes.
final tripTotalsProvider = Provider<({double km, int trips})>((ref) {
  final trips = ref.watch(tripsProvider);
  return (
    km: trips.fold(0.0, (total, trip) => total + trip.distanceKm),
    trips: trips.length,
  );
});

class TripsNotifier extends Notifier<List<Trip>> {
  static const _storageKey = 'trips';

  @override
  List<Trip> build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_storageKey);
    if (saved == null) return const [];
    final list = jsonDecode(saved) as List<Object?>;
    return list
        .map((item) => Trip.fromJson(item as Map<String, Object?>))
        .toList();
  }

  Future<void> add(Trip trip) => _save([trip, ...state]);

  /// Adds several at once (the demo accounts' past trips).
  Future<void> addAll(List<Trip> trips) => _save([...trips, ...state]);

  Future<void> remove(String id) =>
      _save(state.where((trip) => trip.id != id).toList());

  Future<void> clearAll() => _save(const []);

  Future<void> _save(List<Trip> trips) async {
    state = [...trips]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final json = jsonEncode(state.map((trip) => trip.toJson()).toList());
    await ref.read(sharedPreferencesProvider).setString(_storageKey, json);
  }
}

/// The trip being recorded, or null when you're not recording.
///
/// Global (not tied to a screen): you can leave the live-trip screen and
/// the recording keeps going until you press End.
final liveTripProvider = NotifierProvider<LiveTripNotifier, LiveTrip?>(
  LiveTripNotifier.new,
);

class LiveTripNotifier extends Notifier<LiveTrip?> {
  /// Our subscription to the GPS stream. Cancel it, or GPS keeps running.
  StreamSubscription<LatLng>? _subscription;

  @override
  LiveTrip? build() {
    ref.onDispose(() => _subscription?.cancel());
    return null;
  }

  /// Starts recording. Returns false if we may not use location.
  Future<bool> start() async {
    if (state != null) return true; // already recording
    final location = ref.read(locationServiceProvider);
    if (!await location.ensurePermission()) return false;

    state = LiveTrip(startedAt: DateTime.now(), route: const [], distanceKm: 0);
    // Every new GPS point → _onPosition. (Like `stream.subscribe(fn)`.)
    _subscription = location.track().listen(
      _onPosition,
      onError: (Object _) {}, // a lost GPS fix shouldn't crash the trip
    );
    return true;
  }

  void _onPosition(LatLng point) {
    final trip = state;
    if (trip == null) return;
    final last = trip.lastPoint;
    // Add the straight line from the previous point to this one.
    final added = last == null ? 0.0 : distanceKm(last, point);
    state = trip.copyWith(
      route: [...trip.route, point],
      distanceKm: trip.distanceKm + added,
      times: [...trip.times, DateTime.now()], // for the telemetry
    );
  }

  /// Stops recording and saves the trip. Returns it (for the summary).
  Future<Trip?> end() async {
    final live = state;
    if (live == null) return null;
    _stopTracking();

    final endedAt = DateTime.now();
    final trip = Trip(
      id: endedAt.microsecondsSinceEpoch.toString(),
      startedAt: live.startedAt,
      endedAt: endedAt,
      distanceKm: live.distanceKm,
      route: live.route,
      times: live.times,
    );
    state = null;
    await ref.read(tripsProvider.notifier).add(trip);
    return trip;
  }

  /// Stops recording without saving (used by "Restart onboarding").
  void discard() {
    _stopTracking();
    state = null;
  }

  /// Stops listening to GPS. We don't wait for the cancel to finish:
  /// nothing after it depends on that.
  void _stopTracking() {
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) unawaited(subscription.cancel());
  }
}
