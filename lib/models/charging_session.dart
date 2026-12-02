import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';

/// Where a charge happened. Most owners charge at home, overnight.
enum ChargeType {
  home('Home charge', AppIcons.home),
  portable('Portable charger', AppIcons.chargingFill),
  station('Station', AppIcons.place);

  const ChargeType(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// One charge: where, when, how much energy and what it cost.
class ChargingSession {
  const ChargingSession({
    required this.id,
    required this.date,
    required this.stationName,
    required this.kWh,
    required this.costBdt,
    this.type = ChargeType.station,
  });

  final String id;
  final DateTime date;
  final String stationName;
  final double kWh;
  final double costBdt; // Bangladeshi taka
  final ChargeType type;

  /// Taka per kWh for this session (e.g. 12.6).
  double get costPerKwh => kWh == 0 ? 0 : costBdt / kWh;

  /// True if this session is in the same calendar month as [month].
  bool isInMonth(DateTime month) =>
      date.year == month.year && date.month == month.month;

  Map<String, Object?> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'stationName': stationName,
    'kWh': kWh,
    'costBdt': costBdt,
    'type': type.name, // 'home', 'portable', 'station'
  };

  factory ChargingSession.fromJson(Map<String, Object?> json) {
    return ChargingSession(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      stationName: json['stationName'] as String,
      // JSON may give an int (12) or a double (12.5): `num` covers both.
      kWh: (json['kWh'] as num).toDouble(),
      costBdt: (json['costBdt'] as num).toDouble(),
      // Saves from before types existed were all station charges.
      type: ChargeType.values.asNameMap()[json['type']] ?? ChargeType.station,
    );
  }
}

/// Totals for a group of sessions (e.g. this month).
class ChargingSummary {
  const ChargingSummary({
    required this.kWh,
    required this.costBdt,
    required this.sessions,
  });

  /// Adds up [sessions]. `fold` = JS `reduce`, with a starting value.
  factory ChargingSummary.of(Iterable<ChargingSession> sessions) {
    return ChargingSummary(
      kWh: sessions.fold(0.0, (total, session) => total + session.kWh),
      costBdt: sessions.fold(0.0, (total, session) => total + session.costBdt),
      sessions: sessions.length,
    );
  }

  final double kWh;
  final double costBdt;
  final int sessions;

  /// Average taka per kWh, or null if nothing was charged.
  double? get averageCostPerKwh => kWh == 0 ? null : costBdt / kWh;
}
