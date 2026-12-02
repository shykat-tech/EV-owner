import 'package:material_ui/material_ui.dart';

import '../models/club_badge.dart';

/// The colours of one badge stage: a metal (light → mid → dark) and the
/// glow around its emblem. Raw colours live here, in the theme folder.
class TierColors {
  const TierColors({
    required this.light,
    required this.mid,
    required this.dark,
    required this.glow,
  });

  final Color light;
  final Color mid;
  final Color dark;
  final Color glow;

  static const _bronze = TierColors(
    light: Color(0xFFF3C79B),
    mid: Color(0xFFC27A44),
    dark: Color(0xFF5E3015),
    glow: Color(0xFFE89A5C),
  );
  static const _silver = TierColors(
    light: Color(0xFFF5F8FC),
    mid: Color(0xFFAEB8C6),
    dark: Color(0xFF4D5663),
    glow: Color(0xFFD6E2F0),
  );
  static const _gold = TierColors(
    light: Color(0xFFFFE8A3),
    mid: Color(0xFFE2AA3A),
    dark: Color(0xFF6E4A0E),
    glow: Color(0xFFFFC94D),
  );
  static const _royal = TierColors(
    light: Color(0xFFE5D2FF),
    mid: Color(0xFFA77BF3),
    dark: Color(0xFF3E2475),
    glow: Color(0xFFB98CFF),
  );
  static const _diamond = TierColors(
    light: Color(0xFFE6F6FF),
    mid: Color(0xFF7CC6FF),
    dark: Color(0xFF17466F),
    glow: Color(0xFF97CFFF),
  );

  /// Locked medals: no colour yet, just graphite.
  static const locked = TierColors(
    light: Color(0xFF5E6875),
    mid: Color(0xFF3A434F),
    dark: Color(0xFF1A2029),
    glow: Color(0x00000000),
  );

  static TierColors of(BadgeTier tier) => switch (tier) {
    BadgeTier.bronze => _bronze,
    BadgeTier.silver => _silver,
    BadgeTier.gold => _gold,
    BadgeTier.royal => _royal,
    BadgeTier.diamond => _diamond,
  };
}
