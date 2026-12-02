/// A public EV charging station (in Dhaka, or along a highway).
class ChargingStation {
  const ChargingStation({
    required this.name,
    required this.area,
    required this.latitude,
    required this.longitude,
    required this.powerKw,
  });

  final String name;
  final String area;
  final double latitude;
  final double longitude;
  final int powerKw; // charger power, e.g. 60 kW fast / 7 kW slow
}

/// Fixed list of Dhaka stations for the prototype (fake names, rough
/// locations). Used by "Log a session" now and the charging map later.
/// No live availability: CLAUDE.md flow 4.
class DhakaStations {
  DhakaStations._();

  static const List<ChargingStation> all = [
    ChargingStation(
      name: 'Gulshan Avenue Fast Charge',
      area: 'Gulshan 2',
      latitude: 23.7925,
      longitude: 90.4143,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Banani 11 EV Point',
      area: 'Banani',
      latitude: 23.7937,
      longitude: 90.4043,
      powerKw: 22,
    ),
    ChargingStation(
      name: 'Dhanmondi 27 Charging Hub',
      area: 'Dhanmondi',
      latitude: 23.7547,
      longitude: 90.3752,
      powerKw: 50,
    ),
    ChargingStation(
      name: 'Bashundhara R/A Supercharge',
      area: 'Bashundhara',
      latitude: 23.8193,
      longitude: 90.4526,
      powerKw: 120,
    ),
    ChargingStation(
      name: 'Uttara Sector 7 EV Station',
      area: 'Uttara',
      latitude: 23.8693,
      longitude: 90.3925,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Tejgaon Link Road Charger',
      area: 'Tejgaon',
      latitude: 23.7696,
      longitude: 90.4044,
      powerKw: 30,
    ),
    ChargingStation(
      name: 'Mirpur DOHS EV Point',
      area: 'Mirpur',
      latitude: 23.8369,
      longitude: 90.3690,
      powerKw: 22,
    ),
    ChargingStation(
      name: 'Purbachal 300 ft Highway Charge',
      area: 'Purbachal',
      latitude: 23.8301,
      longitude: 90.4834,
      powerKw: 120,
    ),
  ];
}

/// Chargers along the main highways out of Dhaka, for the trip planner.
/// Fake names and rough places until the backend (Phase 8): N1 to
/// Chattogram and Cox’s Bazar, N2 to Sylhet, the Padma Bridge road south.
class HighwayStations {
  HighwayStations._();

  static const List<ChargingStation> all = [
    ChargingStation(
      name: 'Gazipur Chowrasta Charge',
      area: 'Gazipur',
      latitude: 23.999,
      longitude: 90.421,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Meghna Bridge Charge Hub',
      area: 'Daudkandi, Cumilla',
      latitude: 23.535,
      longitude: 90.71,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Cumilla Bishwa Road Charger',
      area: 'Cumilla',
      latitude: 23.445,
      longitude: 91.175,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Feni Mohipal EV Point',
      area: 'Feni',
      latitude: 23.012,
      longitude: 91.398,
      powerKw: 50,
    ),
    ChargingStation(
      name: 'Mirsharai Highway Stop',
      area: 'Mirsharai, Chattogram',
      latitude: 22.77,
      longitude: 91.57,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Chattogram GEC Charge',
      area: 'Chattogram',
      latitude: 22.359,
      longitude: 91.822,
      powerKw: 120,
    ),
    ChargingStation(
      name: 'Chakaria Highway Charger',
      area: 'Chakaria, Cox’s Bazar',
      latitude: 21.77,
      longitude: 92.078,
      powerKw: 50,
    ),
    ChargingStation(
      name: 'Kolatoli Beach Charge',
      area: 'Cox’s Bazar',
      latitude: 21.422,
      longitude: 92.006,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Bhairab Bridge Charge',
      area: 'Bhairab, Kishoreganj',
      latitude: 24.05,
      longitude: 90.98,
      powerKw: 50,
    ),
    ChargingStation(
      name: 'Sreemangal Tea Country Charger',
      area: 'Sreemangal',
      latitude: 24.31,
      longitude: 91.73,
      powerKw: 22,
    ),
    ChargingStation(
      name: 'Sylhet Upashahar EV',
      area: 'Sylhet',
      latitude: 24.89,
      longitude: 91.87,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Padma Bridge North Charge',
      area: 'Mawa, Munshiganj',
      latitude: 23.47,
      longitude: 90.315,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Bhanga Expressway Charge',
      area: 'Bhanga, Faridpur',
      latitude: 23.385,
      longitude: 89.98,
      powerKw: 60,
    ),
    ChargingStation(
      name: 'Barishal Rupatoli EV',
      area: 'Barishal',
      latitude: 22.68,
      longitude: 90.36,
      powerKw: 50,
    ),
    ChargingStation(
      name: 'Kuakata Beach Charger',
      area: 'Kuakata',
      latitude: 21.82,
      longitude: 90.12,
      powerKw: 22,
    ),
  ];
}
