import '../models/club_badge.dart';

/// Every badge in the club, lowest first in each family.
/// Fake until Phase 9: then our team edits badges and rewards in the
/// admin panel and the app downloads this list.
class BadgeCatalog {
  BadgeCatalog._();

  static const List<ClubBadge> distance = [
    ClubBadge(
      id: 'km-100',
      tier: BadgeTier.bronze,
      kind: BadgeKind.distance,
      threshold: 100,
      title: 'First Hundred',
      engraving: '100',
      description: 'Your first 100 km. Silent, smooth and zero exhaust.',
    ),
    ClubBadge(
      id: 'km-500',
      tier: BadgeTier.bronze,
      kind: BadgeKind.distance,
      threshold: 500,
      title: 'Open Road',
      engraving: '500',
      description: '500 km: further than Dhaka to Cox’s Bazar.',
    ),
    ClubBadge(
      id: 'km-1000',
      tier: BadgeTier.silver,
      kind: BadgeKind.distance,
      threshold: 1000,
      title: 'Thousand Club',
      engraving: '1K',
      description: 'A thousand electric kilometres. Welcome to the club.',
      reward: BadgeReward(
        partnerName: 'Shine Auto Detailing',
        offer: 'A free full wash',
        details:
            'Exterior and interior, by hand. Show this QR at any Shine '
            'branch. One per member.',
      ),
    ),
    ClubBadge(
      id: 'km-2500',
      tier: BadgeTier.silver,
      kind: BadgeKind.distance,
      threshold: 2500,
      title: 'Long Haul',
      engraving: '2.5K',
      description: '2,500 km: the length of Bangladesh, three times over.',
    ),
    ClubBadge(
      id: 'km-5000',
      tier: BadgeTier.gold,
      kind: BadgeKind.distance,
      threshold: 5000,
      title: 'Five Thousand',
      engraving: '5K',
      description: '5,000 km without a single litre of fuel.',
      reward: BadgeReward(
        partnerName: 'Tyre House',
        offer: 'Free tyre rotation and check',
        details:
            'Rotation, balancing and a tread check for EV tyres. Show this '
            'QR at the counter.',
      ),
    ),
    ClubBadge(
      id: 'km-10000',
      tier: BadgeTier.gold,
      kind: BadgeKind.distance,
      threshold: 10000,
      title: 'Ten Thousand',
      engraving: '10K',
      description: 'Ten thousand kilometres. A true electric driver.',
      reward: BadgeReward(
        partnerName: 'EV Club Service',
        offer: 'A free 10K health check',
        details:
            'Battery health report, brakes, suspension and software check. '
            'Book through the concierge and show this QR on arrival.',
      ),
    ),
    ClubBadge(
      id: 'km-25000',
      tier: BadgeTier.royal,
      kind: BadgeKind.distance,
      threshold: 25000,
      title: 'Quarter Century',
      engraving: '25K',
      description: '25,000 km: you could have crossed Asia by now.',
    ),
    ClubBadge(
      id: 'km-40000',
      tier: BadgeTier.diamond,
      kind: BadgeKind.distance,
      threshold: 40000,
      title: 'Around the World',
      engraving: '40K',
      description: '40,000 km: the length of the equator, all electric.',
      reward: BadgeReward(
        partnerName: 'Skyline Hotel Sylhet',
        offer: 'A weekend for two',
        details:
            'Two nights with breakfast and free overnight charging. Book '
            'through the concierge.',
      ),
    ),
  ];

  static const List<ClubBadge> years = [
    ClubBadge(
      id: 'year-1',
      tier: BadgeTier.silver,
      kind: BadgeKind.years,
      threshold: 1,
      title: 'First Year',
      engraving: '1',
      description: 'One year with your car. Here’s to many more.',
      reward: BadgeReward(
        partnerName: 'Café Mango',
        offer: 'Dinner for two, on us',
        details: 'A three-course dinner for two. Show this QR when you order.',
      ),
    ),
    ClubBadge(
      id: 'year-2',
      tier: BadgeTier.gold,
      kind: BadgeKind.years,
      threshold: 2,
      title: 'Two Years',
      engraving: '2',
      description: 'Two years of quiet drives together.',
    ),
    ClubBadge(
      id: 'year-3',
      tier: BadgeTier.royal,
      kind: BadgeKind.years,
      threshold: 3,
      title: 'Three Years',
      engraving: '3',
      description: 'Three years in. You know every sound your car makes.',
      reward: BadgeReward(
        partnerName: 'EV Club Service',
        offer: 'A free battery health report',
        details:
            'A full battery health check with a printed report, useful for '
            'warranty and resale. Book through the concierge.',
      ),
    ),
    ClubBadge(
      id: 'year-5',
      tier: BadgeTier.diamond,
      kind: BadgeKind.years,
      threshold: 5,
      title: 'Five Years',
      engraving: '5',
      description: 'Five years. A founding spirit of the club.',
      reward: BadgeReward(
        partnerName: 'Shine Auto Detailing',
        offer: 'A full ceramic detail',
        details: 'Paint correction and ceramic coating. Book by phone.',
      ),
    ),
  ];

  /// Daily streaks: a trip, a charge or a logged drive every day
  /// (one rest day a week allowed).
  static const List<ClubBadge> streak = [
    ClubBadge(
      id: 'streak-7',
      tier: BadgeTier.bronze,
      kind: BadgeKind.streak,
      threshold: 7,
      title: 'Full Week',
      engraving: '7',
      description: 'Seven active days in a row. A habit is forming.',
    ),
    ClubBadge(
      id: 'streak-30',
      tier: BadgeTier.silver,
      kind: BadgeKind.streak,
      threshold: 30,
      title: 'Thirty Days',
      engraving: '30',
      description: 'A month without breaking the chain.',
      reward: BadgeReward(
        partnerName: 'Shine Auto Detailing',
        offer: 'A free interior clean',
        details: 'Vacuum, leather care and glass. Show this QR at any branch.',
      ),
    ),
    ClubBadge(
      id: 'streak-100',
      tier: BadgeTier.gold,
      kind: BadgeKind.streak,
      threshold: 100,
      title: 'Hundred Days',
      engraving: '100',
      description: 'A hundred active days in a row. Remarkable.',
      reward: BadgeReward(
        partnerName: 'Café Mango',
        offer: 'Brunch for two',
        details: 'Weekend brunch for two. Show this QR when you order.',
      ),
    ),
    ClubBadge(
      id: 'streak-365',
      tier: BadgeTier.diamond,
      kind: BadgeKind.streak,
      threshold: 365,
      title: 'Every Day',
      engraving: '365',
      description: 'A whole year without breaking the chain. Legendary.',
      reward: BadgeReward(
        partnerName: 'Skyline Hotel Sylhet',
        offer: 'A night for two',
        details:
            'One night with breakfast and free overnight charging. Book '
            'through the concierge.',
      ),
    ),
  ];

  static const List<ClubBadge> all = [...distance, ...years, ...streak];

  /// The badge with this id, or null.
  static ClubBadge? byId(String id) {
    for (final badge in all) {
      if (badge.id == id) return badge;
    }
    return null;
  }
}
