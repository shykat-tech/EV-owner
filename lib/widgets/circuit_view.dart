import 'dart:math' as math;
import 'dart:ui' show PathMetric;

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

/// A trip drawn as an F1-style circuit that draws itself: the faint track
/// first, then the route lights up from start to finish (three sectors in
/// three greys), with a glowing dot racing at its head.
///
/// Change [replay] (any new number) to draw it again.
class CircuitView extends StatefulWidget {
  const CircuitView({
    super.key,
    required this.route,
    this.replay = 0,
    this.duration = const Duration(milliseconds: 1400),
  });

  final List<LatLng> route;
  final int replay;
  final Duration duration;

  @override
  State<CircuitView> createState() => _CircuitViewState();
}

class _CircuitViewState extends State<CircuitView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // "Remove animations" on: show it finished.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(CircuitView old) {
    super.didUpdateWidget(old);
    if (old.replay != widget.replay &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Nothing to draw: say so, instead of an empty card.
    if (!CircuitGeometry.isDrawable(widget.route)) {
      return const _NoRoute();
    }
    return Semantics(
      label: 'Route of the trip',
      image: true,
      child: CustomPaint(
        size: Size.infinite,
        painter: _CircuitPainter(
          route: widget.route,
          progress: _progress,
          labelStyle: Theme.of(context).textTheme.labelSmall,
        ),
      ),
    );
  }
}

class _CircuitPainter extends CustomPainter {
  // `repaint: progress`: the painter repaints on every animation frame by
  // itself; the widget doesn't rebuild (cheaper).
  _CircuitPainter({
    required this.route,
    required this.progress,
    required this.labelStyle,
  }) : super(repaint: progress);

  final List<LatLng> route;
  final Animation<double> progress;
  final TextStyle? labelStyle;

  static const _sectorColors = [
    AppColors.sector1,
    AppColors.sector2,
    AppColors.sector3,
  ];

  // The fitted path, worked out once per size (not on every frame).
  Size? _cachedSize;
  Path? _cachedPath;

  Path? _pathFor(Size size) {
    if (_cachedSize == size) return _cachedPath;
    final points = CircuitGeometry.fit(route, size, padding: 20);
    _cachedSize = size;
    _cachedPath = points.isEmpty
        ? null
        : (Path()..addPolygon(points, false)); // false: an open line
    return _cachedPath;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _pathFor(size);
    if (path == null) return;
    // PathMetric: measures the line, so we can cut pieces out of it.
    // A line with no length (all points in one spot) can't be measured.
    // toList(): the metrics can only be walked ONCE, so keep them.
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    if (metric.length < 1) return;
    final length = metric.length;
    final drawn = length * progress.value;
    final width = (size.shortestSide / 40).clamp(2.5, 5.0);

    // 1. The whole track, faint: what's still to come.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.circuitGhost,
    );

    // 2. The lit part, sector by sector: a soft glow, then the line.
    for (var s = 0; s < 3; s++) {
      final from = length * s / 3;
      final to = math.min(length * (s + 1) / 3, drawn);
      if (to <= from) break;
      final piece = metric.extractPath(from, to);
      final colour = _sectorColors[s];
      canvas.drawPath(
        piece,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 3
          ..strokeCap = StrokeCap.round
          ..color = colour.withValues(alpha: 0.18)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 1.5),
      );
      canvas.drawPath(
        piece,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = colour,
      );
      // The sector's name beside its middle, once it's lit.
      final middle = length * (s + 0.5) / 3;
      if (drawn >= middle) _label(canvas, metric, middle, 'S${s + 1}', width);
    }

    // 3. Start: a small chequered flag.
    final start = metric.getTangentForOffset(0)!.position;
    _chequer(canvas, start, width * 3.2);

    // 4. The head: a glowing dot while it draws; a ring at the finish.
    if (progress.value > 0 && progress.value < 1) {
      final head = metric.getTangentForOffset(drawn)!.position;
      canvas.drawCircle(
        head,
        width * 3,
        Paint()
          ..color = AppColors.sector1.withValues(alpha: 0.35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 2),
      );
      canvas.drawCircle(head, width * 1.2, Paint()..color = AppColors.sector1);
    } else if (progress.value >= 1) {
      final end = metric.getTangentForOffset(length)!.position;
      if ((end - start).distance > width * 4) {
        canvas.drawCircle(
          end,
          width * 1.6,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width * 0.7
            ..color = AppColors.sector1,
        );
      }
    }
  }

  /// "S1" a little to the side of the line at [offset].
  void _label(
    Canvas canvas,
    PathMetric metric,
    double offset,
    String text,
    double width,
  ) {
    final tangent = metric.getTangentForOffset(offset);
    if (tangent == null) return;
    // The normal: 90° to the direction of the line.
    final normal = Offset(-tangent.vector.dy, tangent.vector.dx);
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: labelStyle?.copyWith(color: AppColors.textTertiary),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final at = tangent.position + normal * (width * 4);
    painter.paint(canvas, at - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  /// A 2×2 black-and-white chequered square centred on [centre].
  void _chequer(Canvas canvas, Offset centre, double size) {
    final cell = size / 2;
    final topLeft = centre - Offset(size / 2, size / 2);
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 2; col++) {
        canvas.drawRect(
          (topLeft + Offset(col * cell, row * cell)) & Size(cell, cell),
          Paint()
            ..color = (row + col).isEven
                ? AppColors.sector1
                : AppColors.background,
        );
      }
    }
    canvas.drawRect(
      topLeft & Size(size, size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = AppColors.sector1,
    );
  }

  @override
  bool shouldRepaint(_CircuitPainter old) =>
      old.route != route || old.labelStyle != labelStyle;
}

/// Shown when a trip has no route to draw (the car didn't move, or GPS
/// had no fix): a faint dashed loop with a start flag, and a short note.
class _NoRoute extends StatelessWidget {
  const _NoRoute();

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
