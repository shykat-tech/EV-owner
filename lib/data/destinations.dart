/// A place people often drive to from Dhaka.
class Destination {
  const Destination({
    required this.id,
    required this.name,
    required this.region,
    required this.lat,
    required this.lng,
    required this.roughKmFromDhaka,
  });

  final String id; // 'coxs-bazar': used in the route's address
  final String name; // "Cox's Bazar"
  final String region; // 'Beach · Chattogram Division'
  final double lat;
  final double lng;

  /// About how far by road from central Dhaka, for the list only.
  /// The planner (Feature 6) works out the real route.
  final int roughKmFromDhaka;
}

/// Popular road trips from Dhaka. Fake data until the backend (Phase 8).
class Destinations {
  Destinations._();

  static const popular = [
    Destination(
      id: 'coxs-bazar',
      name: 'Cox’s Bazar',
      region: 'Beach · Chattogram Division',
      lat: 21.4272,
      lng: 92.0058,
      roughKmFromDhaka: 400,
    ),
    Destination(
      id: 'chattogram',
      name: 'Chattogram',
      region: 'Port city',
      lat: 22.3569,
      lng: 91.7832,
      roughKmFromDhaka: 250,
    ),
    Destination(
      id: 'sylhet',
      name: 'Sylhet',
      region: 'Tea gardens · Sylhet Division',
      lat: 24.8949,
      lng: 91.8687,
      roughKmFromDhaka: 240,
    ),
    Destination(
      id: 'sreemangal',
      name: 'Sreemangal',
      region: 'Tea capital · Moulvibazar',
      lat: 24.3065,
      lng: 91.7296,
      roughKmFromDhaka: 190,
    ),
    Destination(
      id: 'kuakata',
      name: 'Kuakata',
      region: 'Beach · Patuakhali',
      lat: 21.8167,
      lng: 90.1206,
      roughKmFromDhaka: 270,
    ),
    Destination(
      id: 'bandarban',
      name: 'Bandarban',
      region: 'Hills · Chattogram Division',
      lat: 22.1953,
      lng: 92.2184,
      roughKmFromDhaka: 320,
    ),
  ];

  /// The destination with this [id], or null.
  static Destination? byId(String id) {
    for (final destination in popular) {
      if (destination.id == id) return destination;
    }
    return null;
  }
}
