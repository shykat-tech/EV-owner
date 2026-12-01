import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'storage_provider.dart';

/// The ids of the events you're going to. Saved on the phone.
///
/// A Set (not a List): each id can be in it only once, and checking
/// "am I going?" is just `rsvps.contains(id)`.
final rsvpProvider = NotifierProvider<RsvpNotifier, Set<String>>(
  RsvpNotifier.new,
);

class RsvpNotifier extends Notifier<Set<String>> {
  static const _storageKey = 'rsvps';

  @override
  Set<String> build() {
    final saved = ref
        .watch(sharedPreferencesProvider)
        .getStringList(_storageKey);
    return {...?saved}; // `...?` = spread, but skip if null
  }

  /// Going ↔ not going.
  Future<void> toggle(String eventId) async {
    state = state.contains(eventId)
        ? ({...state}..remove(eventId))
        : {...state, eventId};
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_storageKey, state.toList());
  }

  Future<void> clearAll() async {
    state = {};
    await ref.read(sharedPreferencesProvider).remove(_storageKey);
  }
}
