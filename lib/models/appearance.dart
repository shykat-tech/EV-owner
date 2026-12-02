import '../theme/app_palette.dart';

/// The owner's appearance settings (Profile → Appearance). Saved.
class Appearance {
  const Appearance({
    this.accent = AccentChoice.ice,
    this.tone = ToneChoice.navy,
    this.reduceMotion = false,
    this.haptics = true,
  });

  final AccentChoice accent;
  final ToneChoice tone;

  /// Stops the ambient loops (glows, sweeps, floats) and entrance
  /// animations, like Android's "Remove animations".
  final bool reduceMotion;

  /// The small vibrations on taps, swipes and milestones.
  final bool haptics;

  Appearance copyWith({
    AccentChoice? accent,
    ToneChoice? tone,
    bool? reduceMotion,
    bool? haptics,
  }) => Appearance(
    accent: accent ?? this.accent,
    tone: tone ?? this.tone,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    haptics: haptics ?? this.haptics,
  );

  Map<String, Object?> toJson() => {
    'accent': accent.name,
    'tone': tone.name,
    'reduceMotion': reduceMotion,
    'haptics': haptics,
  };

  factory Appearance.fromJson(Map<String, Object?> json) => Appearance(
    accent: AccentChoice.values.asNameMap()[json['accent']] ?? AccentChoice.ice,
    tone: ToneChoice.values.asNameMap()[json['tone']] ?? ToneChoice.navy,
    reduceMotion: json['reduceMotion'] as bool? ?? false,
    haptics: json['haptics'] as bool? ?? true,
  );
}
