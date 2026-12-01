/// A public EV charging station in Dhaka.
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
