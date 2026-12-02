import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

/// A road route from A to B: the line to draw, how long, how far.
class RoadRoute {
  const RoadRoute({
    required this.points,
    required this.distanceKm,
    required this.driveTime,
    this.approximate = false,
  });

  final List<LatLng> points;
  final double distanceKm;
  final Duration driveTime;

  /// True when we couldn't reach the routing server and guessed
  /// (offline): the screen says so.
  final bool approximate;
}

/// Finds road routes with OSRM, a free routing engine on OpenStreetMap
/// data (https://project-osrm.org). No API key.
///
/// Uses Dart's own HttpClient (dart:io), so no extra package is needed.
/// Their public server is for testing only: Phase 8 moves this to our own
/// server (or Google's), and only this file changes.
///
/// Privacy: the start and end points are sent to that server.
class RouteService {
  static const _host = 'router.project-osrm.org';

  /// Roads in Bangladesh are slower than OSRM's car model expects.
  static const trafficFactor = 1.25;

  /// A route has thousands of points; this many are plenty to draw it and
  /// to find chargers along it.
  static const _maxPoints = 400;

  Future<RoadRoute> route(LatLng from, LatLng to) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      // A plain name, nothing about the person (see CLAUDE.md privacy).
      ..userAgent = 'EVClub-prototype';
    try {
      // OSRM wants "longitude,latitude" (x before y).
      final uri = Uri.https(
        _host,
        '/route/v1/driving/'
        '${from.longitude},${from.latitude};${to.longitude},${to.latitude}',
        {'overview': 'full', 'geometries': 'geojson'},
      );
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      if (response.statusCode != 200) return estimate(from, to);
      final body = await response.transform(utf8.decoder).join();
      return _parse(jsonDecode(body) as Map<String, Object?>) ??
          estimate(from, to);
    } on Exception {
      // No internet, timeout, server down: fall back to an estimate.
      return estimate(from, to);
    } finally {
      client.close();
    }
  }

  /// Reads OSRM's answer: routes[0] has distance (m), duration (s) and
  /// the line as GeoJSON [lng, lat] pairs.
  RoadRoute? _parse(Map<String, Object?> json) {
    final routes = json['routes'] as List<Object?>?;
    if (routes == null || routes.isEmpty) return null;
    final first = routes.first as Map<String, Object?>;
    final geometry = first['geometry'] as Map<String, Object?>;
    final coordinates = (geometry['coordinates'] as List<Object?>)
        .cast<List<Object?>>();
    final points = [
      for (final c in coordinates)
        LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
    ];
    return RoadRoute(
      points: _thinOut(points),
      distanceKm: (first['distance'] as num) / 1000,
      driveTime: Duration(
        seconds: ((first['duration'] as num) * trafficFactor).round(),
      ),
    );
  }

  /// Offline guess: a straight line, roads ≈ 1.3 × as long, 55 km/h.
  static RoadRoute estimate(LatLng from, LatLng to) {
    final straight = const Distance(roundResult: false)
        .as(LengthUnit.Kilometer, from, to);
    final km = straight * 1.3;
    return RoadRoute(
      points: [
        for (var i = 0; i <= 50; i++)
          LatLng(
            from.latitude + (to.latitude - from.latitude) * i / 50,
            from.longitude + (to.longitude - from.longitude) * i / 50,
          ),
      ],
      distanceKm: km,
      driveTime: Duration(minutes: (km / 55 * 60).round()),
      approximate: true,
    );
  }

  static List<LatLng> _thinOut(List<LatLng> points) {
    if (points.length <= _maxPoints) return points;
    final step = points.length / _maxPoints;
    return [
      for (var i = 0.0; i < points.length - 1; i += step) points[i.floor()],
      points.last,
    ];
  }
}

/// The app's RouteService. Tests override it with a fake (no network).
final routeServiceProvider = Provider<RouteService>((ref) => RouteService());
