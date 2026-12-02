import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/car.dart';
import '../models/number_plate.dart';
import '../models/owner.dart';
import 'storage_provider.dart';
import 'charging_estimate_provider.dart';
import 'streak_provider.dart';

/// The signed-in owner, or null if nobody has signed in yet.
///
/// Any widget can read it with `ref.watch(ownerProvider)` and will rebuild
/// when it changes (like a global useState / Zustand store).
final ownerProvider = NotifierProvider<OwnerNotifier, Owner?>(
  OwnerNotifier.new,
);

class OwnerNotifier extends Notifier<Owner?> {
  static const _storageKey = 'owner';

  /// The starting value: the owner saved on the phone, if any.
  @override
  Owner? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs.getString(_storageKey);
    if (saved == null) return null;
    return Owner.fromJson(jsonDecode(saved) as Map<String, Object?>);
  }

  /// Saves the owner (end of sign-in). The UI updates right away.
  Future<void> save(Owner owner) async {
    state = owner;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_storageKey, jsonEncode(owner.toJson()));
  }

  /// Saves new profile details (Edit profile). Phase 8: a new number is
  /// verified with an SMS code on the server first.
  Future<void> updateProfile({
    required String name,
    required String phone,
    required String? photoPath,
  }) async {
    final owner = state;
    if (owner == null) return;
    await save(
      owner.withProfile(name: name, phone: phone, photoPath: photoPath),
    );
  }

  /// Saves the car's number plate (Profile → Car details).
  Future<void> updatePlate(NumberPlate plate) async {
    final owner = state;
    if (owner == null) return; // not signed in: nothing to update
    await save(owner.withCar(owner.car.copyWith(plate: plate)));
  }

  /// Saves a new odometer reading, taken now (Car details, or "Log
  /// today" on the streak). Trips from now on are added on top of it.
  Future<void> updateOdometer(double km) async {
    final owner = state;
    if (owner == null) return;
    final reading = OdometerReading(km: km, readAt: DateTime.now());
    await save(owner.withCar(owner.car.copyWith(odometer: reading)));
    // Logging the odometer counts as today's drive for the streak…
    await ref.read(checkInsProvider.notifier).checkIn(reading.readAt);
    // …and is kept, to know the km driven in any month (charging estimate).
    await ref.read(odometerHistoryProvider.notifier).add(reading);
  }

  /// Forgets the owner: signs out, back to Welcome.
  Future<void> clear() async {
    state = null;
    await ref.read(sharedPreferencesProvider).remove(_storageKey);
  }
}
