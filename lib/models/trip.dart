import 'package:latlong2/latlong.dart';

/// A finished drive: when, how far, and the route on the map.
/// No battery data (we have no access to the car).
class Trip {
  const Trip({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.distanceKm,
    required this.route,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;
  final double distanceKm;
  final List<LatLng> route; // GPS points, in order

  Duration get duration => endedAt.difference(startedAt);

  /// Average speed in km/h (0 for a trip shorter than a second).
  double get averageSpeedKmh {
    final hours = duration.inSeconds / 3600;
    return hours == 0 ? 0 : distanceKm / hours;
  }

  bool isInMonth(DateTime month) =>
      startedAt.year == month.year && startedAt.month == month.month;

  Map<String, Object?> toJson() => {
    'id': id,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt.toIso8601String(),
    'distanceKm': distanceKm,
    // Each point as a small [lat, lng] list, to keep the JSON short.
    'route': [
      for (final point in route) [point.latitude, point.longitude],
    ],
  };

  factory Trip.fromJson(Map<String, Object?> json) {
    final route = json['route'] as List<Object?>;
    return Trip(
      id: json['id'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: DateTime.parse(json['endedAt'] as String),
      distanceKm: (json['distanceKm'] as num).toDouble(),
      route: [
        for (final point in route.cast<List<Object?>>())
          LatLng((point[0] as num).toDouble(), (point[1] as num).toDouble()),
      ],
    );
  }
}

/// The trip being recorded right now (not saved until it ends).
class LiveTrip {
  const LiveTrip({
    required this.startedAt,
    required this.route,
    required this.distanceKm,
  });

  final DateTime startedAt;
  final List<LatLng> route;
  final double distanceKm;

  LatLng? get lastPoint => route.isEmpty ? null : route.last;

  LiveTrip copyWith({List<LatLng>? route, double? distanceKm}) {
    return LiveTrip(
      startedAt: startedAt,
      route: route ?? this.route,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }
}
