import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The phone's key-value storage (like localStorage).
///
/// Loading it is async, so main.dart loads it once *before* the app starts
/// and plugs the result in with `overrideWithValue`. After that, any
/// provider can use it without waiting.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main.dart (ProviderScope).',
  );
});
