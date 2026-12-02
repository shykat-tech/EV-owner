/// Badges: medals owners unlock by driving (km), by time with the car
/// (years) and by daily streaks (days). Named `ClubBadge` because Flutter already has a `Badge`
/// widget (the little red dot on icons).
library;

import '../utils/date_format.dart';
import '../utils/number_format.dart';

/// The two families of badges. Each has its own medal shape.
enum BadgeKind {
  distance, // round medal, threshold in km
  years, // hexagonal medal, threshold in years
  streak, // round medal, threshold in days in a row
}

/// The shape drawn in the middle of a medal.
enum BadgeEmblem { star, crown, diamond }

/// A badge's stage: its colour and emblem. Higher stages are rarer.
/// Bronze ★ → Silver ★ → Gold ♛ → Royal ♛ → Diamond ◆.
enum BadgeTier {
  bronze('Bronze', BadgeEmblem.star),
  silver('Silver', BadgeEmblem.star),
  gold('Gold', BadgeEmblem.crown),
  royal('Royal', BadgeEmblem.crown),
  diamond('Diamond', BadgeEmblem.diamond);

  // An "enhanced enum": each value carries its own label and emblem
  // (like a TypeScript enum whose members are objects).
  const BadgeTier(this.label, this.emblem);

  final String label;
  final BadgeEmblem emblem;
}

/// A partner perk that comes with a badge, shown as a QR at the partner.
class BadgeReward {
  const BadgeReward({
    required this.partnerName,
    required this.offer,
    required this.details,
  });

  final String partnerName; // 'Shine Auto Detailing'
  final String offer; // 'A free full wash'
  final String details; // how to use it
}

class ClubBadge {
  const ClubBadge({
    required this.id,
    required this.kind,
    required this.threshold,
    required this.title,
    required this.engraving,
    required this.description,
    required this.tier,
    this.reward,
  });

  final String id; // 'km-1000'
  final BadgeKind kind;

  /// km for distance badges, years for year badges.
  final double threshold;

  final String title; // 'Thousand Club'

  /// The big text on the medal: '1K', '2'.
  final String engraving;

  final String description;
  final BadgeTier tier; // its stage: colour and emblem
  final BadgeReward? reward; // null = a badge without a perk

  /// The small word under the engraving: 'KM', 'YEAR', 'YEARS'.
  String get unit => switch (kind) {
    BadgeKind.distance => 'KM',
    BadgeKind.years => threshold == 1 ? 'YEAR' : 'YEARS',
    BadgeKind.streak => 'DAYS',
  };
}

/// One badge for one owner: how far along they are, and when they got it.
class BadgeProgress {
  const BadgeProgress({
    required this.badge,
    required this.current,
    this.unlockedAt,
    this.expectedAt,
  });

  final ClubBadge badge;

  /// Where the owner is now, in the badge's unit: km driven, years
  /// (with a fraction: 1.5 = a year and a half) or the current streak.
  final double current;

  /// When it was unlocked; null = still locked.
  final DateTime? unlockedAt;

  /// Year badges only, while locked: the anniversary that unlocks it.
  final DateTime? expectedAt;

  bool get isUnlocked => unlockedAt != null;

  /// 0 → 1, for progress rings and bars.
  double get progress => (current / badge.threshold).clamp(0.0, 1.0);

  /// How much is left, in the badge's unit (0 once unlocked).
  double get remaining =>
      isUnlocked ? 0 : (badge.threshold - current).clamp(0, badge.threshold);

  /// One short line for under the medal:
  /// 'Earned Mar 2026' · '140 km to go' · 'Unlocks Mar 2027' ·
  /// '5 days to go'.
  String describe() {
    final unlocked = unlockedAt;
    if (unlocked != null) {
      return 'Earned ${formatMonthShort(unlocked)} ${unlocked.year}';
    }
    final expected = expectedAt;
    if (expected != null) {
      return 'Unlocks ${formatMonthShort(expected)} ${expected.year}';
    }
    if (badge.kind == BadgeKind.streak) {
      return '${formatNumber(remaining)} '
          '${remaining == 1 ? 'day' : 'days'} to go';
    }
    return '${formatNumber(remaining)} km to go';
  }
}
