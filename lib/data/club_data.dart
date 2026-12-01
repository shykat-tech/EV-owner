import 'package:material_ui/material_ui.dart';

import '../models/club_event.dart';

/// Fake club events and partner privileges until the backend (Phase 8).
class ClubData {
  ClubData._();

  /// Upcoming events. Dates are relative to today, so the demo always
  /// has events in the future. Soonest first.
  static List<ClubEvent> upcomingEvents() {
    final today = DateTime.now();
    // "In N days, at H:00".
    DateTime inDays(int days, int hour) =>
        DateTime(today.year, today.month, today.day + days, hour);

    return [
      ClubEvent(
        id: 'purbachal-drive',
        title: 'Club drive to Purbachal',
        startsAt: inDays(4, 7),
        duration: const Duration(hours: 4),
        place: 'Meet at Bashundhara R/A Supercharge',
        description:
            'An early-morning convoy along the 300 ft highway, breakfast by '
            'the lake, and a group photo with all the cars. Arrive fully '
            'charged; there is a fast charger at the meeting point.',
        goingCount: 24,
        icon: Icons.directions_car_outlined,
      ),
      ClubEvent(
        id: 'battery-workshop',
        title: 'Battery care workshop',
        startsAt: inDays(11, 18),
        duration: const Duration(hours: 2),
        place: 'EV Club Lounge, Gulshan 2',
        description:
            'How to make your battery last: charging habits, heat, and '
            'what the warranty covers. Q&A with a certified EV technician.',
        goingCount: 38,
        icon: Icons.battery_charging_full,
      ),
      ClubEvent(
        id: 'owners-dinner',
        title: 'Members’ dinner',
        startsAt: inDays(18, 20),
        duration: const Duration(hours: 3),
        place: 'Rooftop, Banani 11',
        description:
            'Our monthly dinner for members and one guest. Meet other '
            'owners, swap road-trip stories, and hear what is coming to '
            'the club next month.',
        goingCount: 52,
        icon: Icons.restaurant_outlined,
      ),
      ClubEvent(
        id: 'sylhet-trip',
        title: 'Weekend road trip to Sylhet',
        startsAt: inDays(32, 6),
        duration: const Duration(hours: 36),
        place: 'Meet at Purbachal 300 ft Highway Charge',
        description:
            'Two days in the tea gardens. The route is planned around fast '
            'chargers, hotel rooms are pre-booked at a member rate.',
        goingCount: 16,
        icon: Icons.landscape_outlined,
      ),
    ];
  }

  static const List<Privilege> privileges = [
    Privilege(
      id: 'cafe-mango',
      partnerName: 'Café Mango',
      category: 'Dining',
      offer: '15% off your bill',
      details:
          'Show your membership card before you order. Valid at all Dhaka '
          'branches, every day. Not combined with other offers.',
      icon: Icons.local_cafe_outlined,
    ),
    Privilege(
      id: 'shine-detailing',
      partnerName: 'Shine Auto Detailing',
      category: 'Car care',
      offer: 'Free interior clean with any wash',
      details:
          'Book by phone and mention EV Club. One free interior clean per '
          'month per member.',
      icon: Icons.local_car_wash_outlined,
    ),
    Privilege(
      id: 'skyline-hotel',
      partnerName: 'Skyline Hotel Sylhet',
      category: 'Travel',
      offer: '20% off rooms + free EV charging',
      details:
          'Book directly with the hotel and show your card at check-in. '
          'Overnight charging in the hotel car park is free for members.',
      icon: Icons.hotel_outlined,
    ),
    Privilege(
      id: 'tyre-house',
      partnerName: 'Tyre House',
      category: 'Car care',
      offer: '10% off EV tyres',
      details:
          'Low-noise EV tyres in stock for most models. Show your card at '
          'the counter. Free fitting and balancing.',
      icon: Icons.tire_repair_outlined,
    ),
  ];

  /// Finds an event / privilege by id, or null.
  static ClubEvent? eventById(String id) {
    for (final event in upcomingEvents()) {
      if (event.id == id) return event;
    }
    return null;
  }

  static Privilege? privilegeById(String id) {
    for (final privilege in privileges) {
      if (privilege.id == id) return privilege;
    }
    return null;
  }
}
