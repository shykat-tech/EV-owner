import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/owner.dart';
import 'storage_provider.dart';

/// The signed-up owner, or null if onboarding isn't finished yet.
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

  /// Saves the owner (end of onboarding). The UI updates right away.
  Future<void> save(Owner owner) async {
    state = owner;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_storageKey, jsonEncode(owner.toJson()));
  }

  /// Forgets the owner, so onboarding starts again (demo / sign out).
  Future<void> clear() async {
    state = null;
    await ref.read(sharedPreferencesProvider).remove(_storageKey);
  }
}
