import 'package:material_ui/material_ui.dart';

/// A club event: drive, meetup, workshop...
/// Called ClubEvent (not Event) so it doesn't clash with add_2_calendar's Event.
class ClubEvent {
  const ClubEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.duration,
    required this.place,
    required this.description,
    required this.goingCount,
    required this.icon,
  });

  final String id;
  final String title;
  final DateTime startsAt;
  final Duration duration;
  final String place;
  final String description;
  final int goingCount; // others going (without you)
  final IconData icon; // stands in for an event photo for now

  DateTime get endsAt => startsAt.add(duration);
}

/// A partner offer for club members, shown with the membership card.
class Privilege {
  const Privilege({
    required this.id,
    required this.partnerName,
    required this.category,
    required this.offer,
    required this.details,
    required this.icon,
  });

  final String id;
  final String partnerName;
  final String category; // 'Dining', 'Car care'...
  final String offer; // headline, e.g. '15% off'
  final String details; // how to use it, terms
  final IconData icon;
}
