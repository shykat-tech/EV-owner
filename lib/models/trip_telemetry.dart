import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import 'trip.dart';

/// One of the three sectors of a trip (like F1: S1, S2, S3), each a third
/// of the distance.
class Sector {
  const Sector({
    required this.number,
    required this.distanceKm,
    required this.duration,
  });

  final int number; // 1, 2 or 3
  final double distanceKm;
  final Duration duration;

  double get averageSpeedKmh {
    final hours = duration.inMilliseconds / 3600000;
    return hours == 0 ? 0 : distanceKm / hours;
  }
}

/// One sample of the speed trace: how far along the trip (0 → 1) and
/// how fast, in km/h.
typedef SpeedSample = ({double at, double kmh});

/// F1-style data for a trip: a speed trace, three sectors with times, and
/// the top speed. Only for trips that saved a time with every GPS point
/// (see [Trip.times]); [TripTelemetry.of] returns null for the others.
class TripTelemetry {
  const TripTelemetry({
    required this.speedTrace,
    required this.sectors,
    required this.topSpeedKmh,
  });

  final List<SpeedSample> speedTrace;
  final List<Sector> sectors;
  final double topSpeedKmh;

  /// GPS can jump a few metres between fixes, which looks like a burst of
  /// speed. Each speed is averaged with this many neighbours on each side.
  static const _smoothing = 2;

  /// Anything faster is a GPS glitch, not driving.
  static const _maxPlausibleKmh = 220.0;

  static TripTelemetry? of(Trip trip) {
    final times = trip.times;
    final route = trip.route;
    if (times == null || times.length != route.length || route.length < 4) {
      return null;
    }

    // 1. How far along the route each point is (cumulative km).
    const distance = Distance(roundResult: false); // keep the decimals
    final along = <double>[0];
    for (var i = 1; i < route.length; i++) {
      along.add(
        along.last +
            distance.as(LengthUnit.Meter, route[i - 1], route[i]) / 1000,
      );
    }
    final total = along.last;
    if (total <= 0) return null;

    // 2. Speed on each step between two points.
    final raw = <double>[];
    for (var i = 1; i < route.length; i++) {
      final hours = times[i].difference(times[i - 1]).inMilliseconds / 3600000;
      final kmh = hours <= 0 ? 0.0 : (along[i] - along[i - 1]) / hours;
      raw.add(math.min(kmh, _maxPlausibleKmh));
    }

    // 3. Smooth it: each speed becomes the average of its neighbourhood.
    final smooth = [
      for (var i = 0; i < raw.length; i++)
        _average(raw, i - _smoothing, i + _smoothing),
    ];

    // 4. Three sectors: the time when the car passed 1/3 and 2/3 of the way.
    final third = total / 3;
    final boundaries = [
      times.first,
      _timeAt(third, along, times),
      _timeAt(third * 2, along, times),
      times.last,
    ];

    return TripTelemetry(
      speedTrace: [
        for (var i = 0; i < smooth.length; i++)
          // The step's middle, as a fraction of the trip.
          (at: (along[i] + along[i + 1]) / 2 / total, kmh: smooth[i]),
      ],
      sectors: [
        for (var s = 0; s < 3; s++)
          Sector(
            number: s + 1,
            distanceKm: third,
            duration: boundaries[s + 1].difference(boundaries[s]),
          ),
      ],
      topSpeedKmh: smooth.reduce(math.max),
    );
  }

  /// The average of `values[from..to]`, with the range kept inside the list.
  static double _average(List<double> values, int from, int to) {
    final start = math.max(0, from);
    final end = math.min(values.length - 1, to);
    var sum = 0.0;
    for (var i = start; i <= end; i++) {
      sum += values[i];
    }
    return sum / (end - start + 1);
  }

  /// When the car was [km] along the route, between the two GPS points
  /// around it (assuming a steady speed in between).
  static DateTime _timeAt(double km, List<double> along, List<DateTime> times) {
    for (var i = 1; i < along.length; i++) {
      if (along[i] >= km) {
        final span = along[i] - along[i - 1];
        final t = span == 0 ? 0.0 : (km - along[i - 1]) / span;
        final ms = times[i].difference(times[i - 1]).inMilliseconds;
        return times[i - 1].add(Duration(milliseconds: (ms * t).round()));
      }
    }
    return times.last;
  }
}
