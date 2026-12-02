/// How the owner charges: set once in My Vehicle → Charging at home.
/// Used to estimate charging that isn't logged, to pre-fill one-tap logs,
/// and by the trip planner.
class ChargingSetup {
  const ChargingSetup({
    this.hasWallbox = true,
    this.wallboxKw = 7,
    this.hasPortable = true,
    this.homeRate = defaultHomeRate,
  });

  /// A wall charger at home (most EVs in Bangladesh come with one).
  final bool hasWallbox;
  final double wallboxKw; // 7 kW is common; 11 kW on 3-phase

  /// A portable charger for a normal socket (slow, but works anywhere).
  final bool hasPortable;

  /// Home electricity price, taka per kWh.
  final double homeRate;

  static const double defaultHomeRate = 10;

  /// A portable charger on a normal 230 V socket.
  static const double portableKw = 2.3;

  /// Charges at home at all (wall box or portable)?
  bool get chargesAtHome => hasWallbox || hasPortable;

  ChargingSetup copyWith({
    bool? hasWallbox,
    double? wallboxKw,
    bool? hasPortable,
    double? homeRate,
  }) => ChargingSetup(
    hasWallbox: hasWallbox ?? this.hasWallbox,
    wallboxKw: wallboxKw ?? this.wallboxKw,
    hasPortable: hasPortable ?? this.hasPortable,
    homeRate: homeRate ?? this.homeRate,
  );

  Map<String, Object?> toJson() => {
    'hasWallbox': hasWallbox,
    'wallboxKw': wallboxKw,
    'hasPortable': hasPortable,
    'homeRate': homeRate,
  };

  factory ChargingSetup.fromJson(Map<String, Object?> json) => ChargingSetup(
    hasWallbox: json['hasWallbox'] as bool? ?? true,
    wallboxKw: (json['wallboxKw'] as num?)?.toDouble() ?? 7,
    hasPortable: json['hasPortable'] as bool? ?? true,
    homeRate: (json['homeRate'] as num?)?.toDouble() ?? defaultHomeRate,
  );
}
