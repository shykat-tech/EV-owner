import 'package:flutter/services.dart';

/// The app's vibrations, with an off switch (Profile → Appearance →
/// Haptics). Screens call `Haptics.lightImpact()` instead of
/// `HapticFeedback.lightImpact()`; main.dart keeps [enabled] in step with
/// the setting.
abstract final class Haptics {
  static bool enabled = true;

  static Future<void> lightImpact() async {
    if (enabled) await HapticFeedback.lightImpact();
  }

  static Future<void> mediumImpact() async {
    if (enabled) await HapticFeedback.mediumImpact();
  }

  static Future<void> heavyImpact() async {
    if (enabled) await HapticFeedback.heavyImpact();
  }

  static Future<void> selectionClick() async {
    if (enabled) await HapticFeedback.selectionClick();
  }
}
