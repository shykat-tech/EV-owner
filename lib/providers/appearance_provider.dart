import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/appearance.dart';
import 'storage_provider.dart';

/// The owner's appearance settings. main.dart watches this and rebuilds
/// the theme when it changes, so every screen updates at once.
final appearanceProvider = NotifierProvider<AppearanceNotifier, Appearance>(
  AppearanceNotifier.new,
);

class AppearanceNotifier extends Notifier<Appearance> {
  static const _storageKey = 'appearance';

  @override
  Appearance build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_storageKey);
    if (saved == null) return const Appearance();
    return Appearance.fromJson(jsonDecode(saved) as Map<String, Object?>);
  }

  Future<void> update(Appearance appearance) async {
    state = appearance;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_storageKey, jsonEncode(appearance.toJson()));
  }
}
