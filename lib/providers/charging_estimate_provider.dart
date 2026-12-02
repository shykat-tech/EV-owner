import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/car_catalog.dart';
import '../models/car.dart';
import '../models/charging_session.dart';
import '../models/charging_setup.dart';
import '../models/trip.dart';
import '../utils/date_format.dart';
import 'charging_provider.dart';
import 'owner_provider.dart';
import 'storage_provider.dart';
import 'trips_provider.dart';

// --- The calculation (plain functions, easy to test) -----------------------

/// Km driven after [since], from odometer readings and recorded trips:
/// the odometer's rise since [since], plus trips after the last reading
/// (trips before it are already in the odometer).
double kmDrivenSince(
  DateTime since, {
  required List<OdometerReading> readings,
  required List<Trip> trips,
}) {
  final sorted = [...readings]..sort((a, b) => a.readAt.compareTo(b.readAt));
  var km = 0.0;
  final top = sorted.isEmpty ? null : sorted.last;

  if (top != null && top.readAt.isAfter(since)) {
    // The reading at or before [since]; none → the first one after it.
    final before = sorted.where((r) => !r.readAt.isAfter(since));
    final base = before.isEmpty ? sorted.first : before.last;
    km += math.max(0, top.km - base.km);
  }
  // Trips after both [since] and the last reading.
  final cutoff = top != null && top.readAt.isAfter(since) ? top.readAt : since;
  for (final trip in trips) {
    if (trip.startedAt.isAfter(cutoff)) km += trip.distanceKm;
  }
  return km;
}

/// This month's charging: what was logged, plus an estimate of the rest
/// (charged at home, unlogged) from the km driven.
class MonthCharging {
  const MonthCharging({
    required this.kmDriven,
    required this.consumption,
    required this.loggedKwh,
    required this.loggedCost,
    required this.loggedCount,
    required this.estimatedKwh,
    required this.estimatedCost,
  });

  final double kmDriven;

  /// kWh per km (battery ÷ range): 0.18 for a BYD Seal.
  final double consumption;

  final double loggedKwh;
  final double loggedCost;
  final int loggedCount;

  /// Energy used but not logged: assumed charged at home.
  final double estimatedKwh;
  final double estimatedCost;

  double get totalKwh => loggedKwh + estimatedKwh;
  double get totalCost => loggedCost + estimatedCost;
  double? get averagePerKwh => totalKwh == 0 ? null : totalCost / totalKwh;
  bool get hasEstimate => estimatedKwh > 0.05;
}

MonthCharging monthCharging({
  required DateTime now,
  required List<ChargingSession> sessions,
  required List<OdometerReading> readings,
  required List<Trip> trips,
  required double consumption,
  required ChargingSetup setup,
}) {
  final monthStart = DateTime(now.year, now.month);
  final logged = [
    for (final s in sessions)
      if (s.isInMonth(now)) s,
  ];
  final loggedKwh = logged.fold(0.0, (sum, s) => sum + s.kWh);
  final km = kmDrivenSince(monthStart, readings: readings, trips: trips);
  // What the km used, minus what was logged: the rest came from home.
  final unlogged = setup.chargesAtHome
      ? math.max(0.0, km * consumption - loggedKwh)
      : 0.0;
  return MonthCharging(
    kmDriven: km,
    consumption: consumption,
    loggedKwh: loggedKwh,
    loggedCost: logged.fold(0.0, (sum, s) => sum + s.costBdt),
    loggedCount: logged.length,
    estimatedKwh: unlogged,
    estimatedCost: unlogged * setup.homeRate,
  );
}

/// "Charged at home?": what to offer to log in one tap.
class HomeChargeSuggestion {
  const HomeChargeSuggestion({
    required this.type,
    required this.kmSince,
    required this.kWh,
    required this.costBdt,
  });

  final ChargeType type; // home (wall box) or portable
  final double kmSince;
  final double kWh;
  final double costBdt;
}

/// Suggest logging a home charge when you've driven enough since the last
/// logged charge (≥ 3 kWh used), nothing's logged today, and you didn't
/// say "Not now" today. Null = nothing to suggest.
HomeChargeSuggestion? homeChargeSuggestion({
  required DateTime now,
  required List<ChargingSession> sessions, // newest first
  required List<OdometerReading> readings,
  required List<Trip> trips,
  required double consumption,
  required double batteryKwh,
  required ChargingSetup setup,
  DateTime? dismissedOn,
}) {
  if (!setup.chargesAtHome) return null;
  final today = dateOnly(now);
  if (dismissedOn != null && dateOnly(dismissedOn) == today) return null;
  if (sessions.any((s) => dateOnly(s.date) == today)) return null;

  // Since the last charge, but at most two weeks back.
  final twoWeeks = now.subtract(const Duration(days: 14));
  final last = sessions.isEmpty ? null : sessions.first.date;
  final since = last == null || last.isBefore(twoWeeks) ? twoWeeks : last;

  final km = kmDrivenSince(since, readings: readings, trips: trips);
  // A home charge tops up to ~80% at most.
  final kWh = math.min(km * consumption, batteryKwh * 0.8);
  if (kWh < 3) return null;
  return HomeChargeSuggestion(
    type: setup.hasWallbox ? ChargeType.home : ChargeType.portable,
    kmSince: km,
    kWh: kWh,
    costBdt: kWh * setup.homeRate,
  );
}

// --- Providers ----------------------------------------------------------------

/// The owner's charging setup. Saved on the phone.
final chargingSetupProvider =
    NotifierProvider<ChargingSetupNotifier, ChargingSetup>(
      ChargingSetupNotifier.new,
    );

class ChargingSetupNotifier extends Notifier<ChargingSetup> {
  static const _storageKey = 'charging_setup';

  @override
  ChargingSetup build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_storageKey);
    if (saved == null) return const ChargingSetup();
    return ChargingSetup.fromJson(jsonDecode(saved) as Map<String, Object?>);
  }

  Future<void> update(ChargingSetup setup) async {
    state = setup;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_storageKey, jsonEncode(setup.toJson()));
  }

  Future<void> clear() async {
    state = const ChargingSetup();
    await ref.read(sharedPreferencesProvider).remove(_storageKey);
  }
}

/// Every odometer reading the owner saved (oldest first). Only storage:
/// [odometerReadingsProvider] adds the car's current reading. (This one
/// must not watch the owner: the owner writes into it, which would make
/// a loop.)
final odometerHistoryProvider =
    NotifierProvider<OdometerHistoryNotifier, List<OdometerReading>>(
      OdometerHistoryNotifier.new,
    );

class OdometerHistoryNotifier extends Notifier<List<OdometerReading>> {
  static const _storageKey = 'odometer_history';

  @override
  List<OdometerReading> build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_storageKey);
    if (saved == null) return const [];
    return [
      for (final item in jsonDecode(saved) as List<Object?>)
        OdometerReading.fromJson(item as Map<String, Object?>),
    ];
  }

  Future<void> add(OdometerReading reading) async {
    state = [...state, reading]..sort((a, b) => a.readAt.compareTo(b.readAt));
    await ref
        .read(sharedPreferencesProvider)
        .setString(
          _storageKey,
          jsonEncode([for (final r in state) r.toJson()]),
        );
  }

  Future<void> clear() async {
    await ref.read(sharedPreferencesProvider).remove(_storageKey);
    ref.invalidateSelf();
  }
}

/// All known odometer readings, oldest first: the saved history plus the
/// car's current reading (set by the admin, or the latest update).
/// Derived, so it never loops back into the owner.
final odometerReadingsProvider = Provider<List<OdometerReading>>((ref) {
  final list = [...ref.watch(odometerHistoryProvider)];
  final current = ref.watch(ownerProvider)?.car.odometer;
  if (current != null && !list.any((r) => r.readAt == current.readAt)) {
    list.add(current);
  }
  return list..sort((a, b) => a.readAt.compareTo(b.readAt));
});

/// The owner's car: kWh per km and battery size (from the catalogue).
final carEnergyProvider = Provider<({double consumption, double batteryKwh})>((
  ref,
) {
  final car = ref.watch(ownerProvider)?.car;
  final specs = car == null ? null : CarCatalog.modelOf(car.brand, car.model);
  if (specs == null) return (consumption: 0.2, batteryKwh: 60);
  return (
    consumption: specs.batteryKwh / specs.rangeKm,
    batteryKwh: specs.batteryKwh,
  );
});

/// This month: logged + estimated. Used by the Charging page and Home.
final monthChargingProvider = Provider<MonthCharging>((ref) {
  return monthCharging(
    now: DateTime.now(),
    sessions: ref.watch(chargingProvider),
    readings: ref.watch(odometerReadingsProvider),
    trips: ref.watch(tripsProvider),
    consumption: ref.watch(carEnergyProvider).consumption,
    setup: ref.watch(chargingSetupProvider),
  );
});

/// The day the owner said "Not now" to the home-charge card.
final homeNudgeDismissedProvider =
    NotifierProvider<HomeNudgeDismissedNotifier, DateTime?>(
      HomeNudgeDismissedNotifier.new,
    );

class HomeNudgeDismissedNotifier extends Notifier<DateTime?> {
  static const _storageKey = 'home_charge_nudge_dismissed';

  @override
  DateTime? build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_storageKey);
    return saved == null ? null : DateTime.parse(saved);
  }

  Future<void> dismissToday() async {
    state = DateTime.now();
    await ref
        .read(sharedPreferencesProvider)
        .setString(_storageKey, state!.toIso8601String());
  }
}

/// The "Charged at home?" card's offer, or null (nothing to ask).
final homeChargeSuggestionProvider = Provider<HomeChargeSuggestion?>((ref) {
  final energy = ref.watch(carEnergyProvider);
  return homeChargeSuggestion(
    now: DateTime.now(),
    sessions: ref.watch(chargingProvider),
    readings: ref.watch(odometerReadingsProvider),
    trips: ref.watch(tripsProvider),
    consumption: energy.consumption,
    batteryKwh: energy.batteryKwh,
    setup: ref.watch(chargingSetupProvider),
    dismissedOn: ref.watch(homeNudgeDismissedProvider),
  );
});

/// How much a home top-up would be now: the energy used since the last
/// logged charge (at most a week back), capped at 80% of the battery.
/// Pre-fills the quick log; 20 kWh when there's nothing to go on.
final homeTopUpKwhProvider = Provider<double>((ref) {
  final energy = ref.watch(carEnergyProvider);
  final sessions = ref.watch(chargingProvider);
  final now = DateTime.now();
  final weekAgo = now.subtract(const Duration(days: 7));
  final last = sessions.isEmpty ? null : sessions.first.date;
  final since = last == null || last.isBefore(weekAgo) ? weekAgo : last;
  final km = kmDrivenSince(
    since,
    readings: ref.watch(odometerReadingsProvider),
    trips: ref.watch(tripsProvider),
  );
  final kWh = math.min(km * energy.consumption, energy.batteryKwh * 0.8);
  return kWh < 1 ? 20 : kWh;
});
