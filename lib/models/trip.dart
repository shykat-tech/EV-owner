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
    this.times,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;
  final double distanceKm;
  final List<LatLng> route; // GPS points, in order

  /// When each point of [route] was recorded (same order, same length).
  /// Null for trips saved before we kept times: no telemetry for those.
  final List<DateTime>? times;

  /// "Evening drive", from when it started; "Road trip" when it's long.
  String get title {
    if (distanceKm >= 100) return 'Road trip';
    final hour = startedAt.hour;
    if (hour >= 5 && hour < 12) return 'Morning drive';
    if (hour >= 12 && hour < 17) return 'Afternoon drive';
    if (hour >= 17 && hour < 21) return 'Evening drive';
    return 'Night drive';
  }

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
    // Times as milliseconds since 1970: a number is shorter than ISO text.
    'times': times?.map((t) => t.millisecondsSinceEpoch).toList(),
  };

  factory Trip.fromJson(Map<String, Object?> json) {
    final route = json['route'] as List<Object?>;
    final times = json['times'] as List<Object?>?; // missing in old saves
    return Trip(
      id: json['id'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: DateTime.parse(json['endedAt'] as String),
      distanceKm: (json['distanceKm'] as num).toDouble(),
      route: [
        for (final point in route.cast<List<Object?>>())
          LatLng((point[0] as num).toDouble(), (point[1] as num).toDouble()),
      ],
      times: times == null
          ? null
          : [
              for (final ms in times)
                DateTime.fromMillisecondsSinceEpoch((ms as num).toInt()),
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
    this.times = const [],
  });

  final DateTime startedAt;
  final List<LatLng> route;
  final double distanceKm;
  final List<DateTime> times; // when each route point came in

  LatLng? get lastPoint => route.isEmpty ? null : route.last;

  LiveTrip copyWith({
    List<LatLng>? route,
    double? distanceKm,
    List<DateTime>? times,
  }) {
    return LiveTrip(
      startedAt: startedAt,
      route: route ?? this.route,
      distanceKm: distanceKm ?? this.distanceKm,
      times: times ?? this.times,
    );
  }
}
