import 'dart:math' as math;

// `show LatLng`: latlong2 also has a class called Path, which would hide
// Flutter's drawing Path. We only need LatLng from it.
import 'package:latlong2/latlong.dart' show Distance, LatLng, LengthUnit;
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Turns GPS points into a smooth "circuit" that fits a box, the way F1
/// draws a track: no map, just the shape.
///
/// Plain functions (no widgets), so they're easy to test.
abstract final class CircuitGeometry {
  /// A route that never gets further than this from its start (metres)
  /// has nothing to draw: the car (or the emulator) didn't move.
  static const minSpreadMetres = 30.0;

  /// True if the route moved far enough to be drawn as a circuit.
  static bool isDrawable(List<LatLng> route) {
    if (route.length < 2) return false;
    const distance = Distance(roundResult: false);
    for (final point in route) {
      if (distance.as(LengthUnit.Meter, route.first, point) >=
          minSpreadMetres) {
        return true;
      }
    }
    return false;
  }

  /// More points than this are thinned out first (smoothing is per point).
  static const _maxPoints = 120;

  /// 1. Flatten the globe: longitude shrinks towards the poles (cos lat),
  ///    and screen y grows downwards (so y = -lat).
  /// 2. Turn the shape so its longest direction runs left → right (the
  ///    cards are wide), and the start sits on the left.
  /// 3. Round the corners (Chaikin smoothing).
  /// 4. Scale and centre it inside [size], [padding] from the edges.
  static List<Offset> fit(
    List<LatLng> route,
    Size size, {
    double padding = 16,
  }) {
    if (route.length < 2) return const [];

    final thin = _thinOut(route);
    final cosLat = math.cos(thin.first.latitude * math.pi / 180);
    var points = [
      for (final p in thin) Offset(p.longitude * cosLat, -p.latitude),
    ];

    points = _rotate(points, -_mainAngle(points));
    // Start on the right? Turn it half a turn (a mirror would change the
    // shape of the real roads; a rotation doesn't).
    if (points.first.dx > points.last.dx) points = _rotate(points, math.pi);

    points = _smooth(_smooth(points));
    return _scaleInto(points, size, padding);
  }

  static List<LatLng> _thinOut(List<LatLng> route) {
    if (route.length <= _maxPoints) return route;
    final step = route.length / _maxPoints;
    return [
      for (var i = 0.0; i < route.length - 1; i += step) route[i.floor()],
      route.last,
    ];
  }

  /// The direction the points spread out most (principal axis), in
  /// radians. From their covariance: the same maths as a best-fit line.
  static double _mainAngle(List<Offset> points) {
    final n = points.length;
    final mx = points.fold(0.0, (sum, p) => sum + p.dx) / n;
    final my = points.fold(0.0, (sum, p) => sum + p.dy) / n;
    var xx = 0.0, yy = 0.0, xy = 0.0;
    for (final p in points) {
      xx += (p.dx - mx) * (p.dx - mx);
      yy += (p.dy - my) * (p.dy - my);
      xy += (p.dx - mx) * (p.dy - my);
    }
    return 0.5 * math.atan2(2 * xy, xx - yy);
  }

  static List<Offset> _rotate(List<Offset> points, double angle) {
    final c = math.cos(angle), s = math.sin(angle);
    return [
      for (final p in points) Offset(p.dx * c - p.dy * s, p.dx * s + p.dy * c),
    ];
  }

  /// Chaikin's corner cutting: every corner is replaced by two points a
  /// quarter of the way along its sides. Twice = smooth curves.
  static List<Offset> _smooth(List<Offset> points) {
    if (points.length < 3) return points;
    return [
      points.first,
      for (var i = 0; i < points.length - 1; i++) ...[
        Offset.lerp(points[i], points[i + 1], 0.25)!,
        Offset.lerp(points[i], points[i + 1], 0.75)!,
      ],
      points.last,
    ];
  }

  static List<Offset> _scaleInto(
    List<Offset> points,
    Size size,
    double padding,
  ) {
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final p in points) {
      minX = math.min(minX, p.dx);
      maxX = math.max(maxX, p.dx);
      minY = math.min(minY, p.dy);
      maxY = math.max(maxY, p.dy);
    }
    final w = math.max(maxX - minX, 1e-9); // never divide by 0
    final h = math.max(maxY - minY, 1e-9);
    final room = Size(size.width - padding * 2, size.height - padding * 2);
    // One scale for both directions, so the shape isn't stretched.
    final scale = math.min(room.width / w, room.height / h);
    final dx = padding + (room.width - w * scale) / 2;
    final dy = padding + (room.height - h * scale) / 2;
    return [
      for (final p in points)
        Offset(dx + (p.dx - minX) * scale, dy + (p.dy - minY) * scale),
    ];
  }
}

/// Shown when a trip has no route to draw (the car didn't move, or GPS
/// had no fix): a faint dashed loop with a start flag, and a short note.
class NoRouteRecorded extends StatelessWidget {
  const NoRouteRecorded({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CustomPaint(size: Size(96, 40), painter: _DashedLoopPainter()),
          const SizedBox(height: 8),
          Text(
            'No route recorded',
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}

/// A faint dashed oval (an empty track) with a small dot where it starts.
class _DashedLoopPainter extends CustomPainter {
  const _DashedLoopPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final oval = (Offset.zero & size).deflate(2);
    final metric = (Path()..addOval(oval)).computeMetrics().first;
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = AppColors.textTertiary.withValues(alpha: 0.6);
    for (var d = 0.0; d < metric.length; d += 10) {
      canvas.drawPath(metric.extractPath(d, d + 5), dash);
    }
    canvas.drawCircle(
      metric.getTangentForOffset(0)!.position,
      3.5,
      Paint()..color = AppColors.textSecondary,
    );
  }

  @override
  bool shouldRepaint(_DashedLoopPainter old) => false;
}
