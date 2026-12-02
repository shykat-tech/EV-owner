import 'dart:math' as math;

import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'circuit_view.dart';

/// A trip's route as a minimal sketch (the closed trip card): a calm
/// background with faint contour lines, like a topographic map, and only
/// the route from start (dot) to end (pin). No tiles, no labels: quiet,
/// and nothing to download. The real map shows when the card opens.
class RouteSketch extends StatelessWidget {
  const RouteSketch({super.key, required this.route, this.seed = 0});

  final List<LatLng> route;

  /// Varies the contour lines from trip to trip (e.g. the trip id's hash),
  /// so the cards don't all look the same.
  final int seed;

  @override
  Widget build(BuildContext context) {
    if (!CircuitGeometry.isDrawable(route)) return const NoRouteRecorded();
    return Semantics(
      label: 'Route of the trip',
      image: true,
      child: CustomPaint(
        size: Size.infinite,
        painter: _SketchPainter(route: route, seed: seed),
      ),
    );
  }
}

class _SketchPainter extends CustomPainter {
  _SketchPainter({required this.route, required this.seed});

  final List<LatLng> route;
  final int seed;

  /// The tone when this was drawn: a new background tone repaints.
  final Color tone = AppColors.backgroundTop;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. A quiet ground: slate, a little lighter towards the top left.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.backgroundTop.withValues(alpha: 0.55),
            AppColors.backdropBase.withValues(alpha: 0.35),
          ],
        ).createShader(rect),
    );

    // 2. Contour lines: wobbly rings around a point, like height lines on
    //    a hiking map. Each ring is a circle whose radius wobbles with
    //    the angle (two sine waves), different per trip ([seed]).
    final random = math.Random(seed);
    final centre = Offset(
      size.width * (0.3 + random.nextDouble() * 0.4),
      size.height * (0.3 + random.nextDouble() * 0.4),
    );
    final phase = random.nextDouble() * math.pi * 2;
    final contour = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.textPrimary.withValues(alpha: 0.06);
    for (var ring = 1; ring <= 9; ring++) {
      final base = ring * size.shortestSide * 0.16;
      final path = Path();
      for (var i = 0; i <= 72; i++) {
        final a = i / 72 * math.pi * 2;
        final wobble =
            1 +
            0.12 * math.sin(3 * a + phase + ring * 0.4) +
            0.06 * math.sin(5 * a - phase);
        final p =
            centre + Offset(math.cos(a) * 1.5, math.sin(a)) * base * wobble;
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, contour);
    }

    // 3. The route: smoothed and fitted into the box, a dark outline
    //    under a white line.
    final points = CircuitGeometry.fit(route, size, padding: 28);
    if (points.length < 2) return;
    final line = Path()..addPolygon(points, false);
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.background.withValues(alpha: 0.6),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.pill,
    );

    // 4. Start: a white dot with a dark ring. End: a pin (a ring with a
    //    dot in the middle).
    final start = points.first, end = points.last;
    canvas.drawCircle(start, 6.5, Paint()..color = AppColors.background);
    canvas.drawCircle(start, 4.5, Paint()..color = AppColors.pill);
    canvas.drawCircle(end, 9, Paint()..color = AppColors.pill);
    canvas.drawCircle(end, 3.5, Paint()..color = AppColors.background);
  }

  @override
  bool shouldRepaint(_SketchPainter old) =>
      old.route != route || old.seed != seed || old.tone != tone;
}
