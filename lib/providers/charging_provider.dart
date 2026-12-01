import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/charging_session.dart';
import 'storage_provider.dart';

/// All charging sessions, newest first. Saved on the phone.
final chargingProvider =
    NotifierProvider<ChargingNotifier, List<ChargingSession>>(
      ChargingNotifier.new,
    );

/// This month's totals, *derived* from [chargingProvider].
///
/// A plain Provider that watches another provider: it recalculates
/// automatically whenever the sessions change (like React's useMemo
/// with the sessions as dependency).
final thisMonthChargingProvider = Provider<ChargingSummary>((ref) {
  final sessions = ref.watch(chargingProvider);
  final now = DateTime.now();
  return ChargingSummary.of(sessions.where((s) => s.isInMonth(now)));
});

class ChargingNotifier extends Notifier<List<ChargingSession>> {
  static const _storageKey = 'charging_sessions';

  @override
  List<ChargingSession> build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_storageKey);
    if (saved == null) return const [];
    final list = jsonDecode(saved) as List<Object?>;
    return _newestFirst(
      list
          .map((item) => ChargingSession.fromJson(item as Map<String, Object?>))
          .toList(),
    );
  }

  Future<void> add(ChargingSession session) => _save([...state, session]);

  Future<void> remove(String id) =>
      _save(state.where((session) => session.id != id).toList());

  Future<void> clearAll() => _save(const []);

  Future<void> _save(List<ChargingSession> sessions) async {
    state = _newestFirst(sessions);
    final json = jsonEncode(state.map((session) => session.toJson()).toList());
    await ref.read(sharedPreferencesProvider).setString(_storageKey, json);
  }

  List<ChargingSession> _newestFirst(List<ChargingSession> sessions) =>
      [...sessions]..sort((a, b) => b.date.compareTo(a.date));
}
