import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/trip_telemetry.dart';
import '../theme/app_colors.dart';
import '../utils/number_format.dart';

/// An F1-style speed trace: speed (up) along the trip (left → right),
/// a soft fill under the line, dashed lines between the three sectors and
/// a dot on the top speed.
class SpeedTrace extends StatelessWidget {
  const SpeedTrace({super.key, required this.telemetry});

  final TripTelemetry telemetry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Speed trace. Top speed ${formatNumber(telemetry.topSpeedKmh)} km/h',
      excludeSemantics: true,
      child: CustomPaint(
        size: Size.infinite,
        painter: _SpeedTracePainter(
          telemetry: telemetry,
          labelStyle: Theme.of(context).textTheme.labelSmall,
        ),
      ),
    );
  }
}

class _SpeedTracePainter extends CustomPainter {
  _SpeedTracePainter({required this.telemetry, required this.labelStyle});

  final TripTelemetry telemetry;
  final TextStyle? labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final samples = telemetry.speedTrace;
    if (samples.length < 2) return;

    // Room on top for the "Top" label; 10% headroom over the top speed.
    const top = 18.0;
    final maxKmh = math.max(telemetry.topSpeedKmh * 1.1, 1);
    Offset at(SpeedSample s) => Offset(
      s.at * size.width,
      size.height - (s.kmh / maxKmh) * (size.height - top),
    );

    // Sector dividers: dashed vertical hairlines at 1/3 and 2/3.
    final dash = Paint()
      ..color = AppColors.hairline
      ..strokeWidth = 0.6;
    for (final x in [size.width / 3, size.width * 2 / 3]) {
      for (var y = top; y < size.height; y += 6) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, math.min(y + 3, size.height)),
          dash,
        );
      }
    }

    final line = Path()..addPolygon([for (final s in samples) at(s)], false);
    // The fill: the line, then down to the bottom and back to the start.
    final fill = Path.from(line)
      ..lineTo(at(samples.last).dx, size.height)
      ..lineTo(at(samples.first).dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.sector1.withValues(alpha: 0.22),
            AppColors.sector1.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.sector1,
    );

    // The top speed: a dot and its number above it.
    final peak = samples.reduce((a, b) => a.kmh >= b.kmh ? a : b);
    final point = at(peak);
    canvas.drawCircle(point, 3.5, Paint()..color = AppColors.sector1);
    final label = TextPainter(
      text: TextSpan(
        text: 'Top ${formatNumber(telemetry.topSpeedKmh)} km/h',
        style: labelStyle?.copyWith(color: AppColors.textSecondary),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // Keep the label inside the graph, even for a peak at the very edge.
    final x = (point.dx - label.width / 2).clamp(0.0, size.width - label.width);
    label.paint(canvas, Offset(x, math.max(0, point.dy - label.height - 6)));
    label.dispose();
  }

  @override
  bool shouldRepaint(_SpeedTracePainter old) =>
      old.telemetry != telemetry || old.labelStyle != labelStyle;
}
