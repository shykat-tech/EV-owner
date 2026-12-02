import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/club_badge.dart';
import '../../models/vehicle_document.dart';
import '../../providers/badges_provider.dart';
import '../../providers/charging_estimate_provider.dart';
import '../../providers/charging_provider.dart';
import '../../providers/documents_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/number_format.dart';
import '../../widgets/motion.dart';
import '../garage/documents_screen.dart';

/// The sideways row of gauge cards under the hero card (swipe it):
/// Driven · This month · Charging price · Document.
///
/// Frosted cards like the rest of the UI. The light-blue parts glow and
/// breathe slowly (every ~6 s), very softly.
class GaugeRow extends ConsumerWidget {
  const GaugeRow({super.key});

  static const double height = 168;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsProvider);
    final sessions = ref.watch(chargingProvider);
    // Logged + estimated home charging (charging_estimate_provider).
    final month = ref.watch(monthChargingProvider);
    final km = ref.watch(drivenKmProvider); // odometer + recent trips
    final nextBadge = ref.watch(nextBadgeProvider);
    final today = DateTime.now();

    // Driven: the dial shows progress to the next distance badge.
    final toMilestone = nextBadge?.badge.kind == BadgeKind.distance
        ? nextBadge!.progress
        : (km % 1000) / 1000;

    // Charging price this month, on a 0–25 ৳/kWh dial.
    final price = month.averagePerKwh;

    // Next document: the tick arc fills over its last 30 days.
    final VehicleDocument? next = documents.isEmpty ? null : documents.first;
    final days = next?.daysLeft(today);
    const window = VehicleDocument.dueSoonDays;
    final docProgress = days == null
        ? 0.0
        : (1 - days / window).clamp(0.0, 1.0).toDouble();

    final cards = [
      _GaugeCard(
        label: 'Driven',
        graphic: (glow) => _Dial(progress: toMilestone, glow: glow),
        value: formatNumber(km, decimals: km < 100 ? 1 : 0),
        unit: 'km',
        onTap: () => context.go('/garage/trips'),
      ),
      _GaugeCard(
        label: 'This month',
        graphic: (glow) => _MiniBars(
          values: [for (final s in sessions.take(7).toList().reversed) s.kWh],
          glow: glow,
        ),
        value: formatNumber(month.totalKwh),
        unit: 'kWh',
        onTap: () => context.go('/garage/charging'),
      ),
      _GaugeCard(
        label: 'Charging price',
        graphic: (glow) =>
            _Dial(progress: price == null ? 0 : price / 25, glow: glow),
        value: price == null ? '–' : '৳${formatNumber(price, decimals: 1)}',
        unit: 'per kWh',
        onTap: () => context.go('/garage/charging'),
      ),
      _GaugeCard(
        label: next?.type.label ?? 'Document',
        graphic: (glow) => _TickArc(progress: docProgress, glow: glow),
        value: days == null ? 'Add' : '${math.max(days, 0)}',
        unit: days == null
            ? 'reminders'
            : (days == 1 ? 'day left' : 'days left'),
        onTap: () => context.go(
          next == null ? DocumentsScreen.addPath : '/garage/documents',
        ),
      ),
    ];

    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm + 2),
        itemBuilder: (context, index) => cards[index],
      ),
    );
  }
}

/// One gauge card: the label, the graphic (given the glow 0 → 1), then
/// a big value with its unit. Frosted, with a light rim.
class _GaugeCard extends StatelessWidget {
  const _GaugeCard({
    required this.label,
    required this.graphic,
    required this.value,
    required this.unit,
    this.onTap,
  });

  final String label;
  final Widget Function(double glow) graphic;
  final String value;
  final String unit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Pressable(
      onTap: onTap,
      child: Container(
        width: 136,
        padding: const EdgeInsets.all(AppSpacing.md - 2),
        decoration: AppShapes.frostedCard(AppRadius.lg - 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Expanded(
              child: Center(
                // The glow breathes; the graphic redraws with it.
                child: AmbientLoop(
                  duration: const Duration(seconds: 3),
                  builder: (context, glow, _) => graphic(glow),
                ),
              ),
            ),
            _Value(value: value, unit: unit),
          ],
        ),
      ),
    );
  }
}

/// "12 days left": the value large and light, the unit small and grey,
/// as one text (so it reads naturally: "1.1 km").
class _Value extends StatelessWidget {
  const _Value({required this.value, required this.unit});

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          text: value,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w400,
            letterSpacing: -0.6,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          children: [
            TextSpan(
              text: ' $unit',
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        maxLines: 1,
      ),
    );
  }
}

/// The soft light-blue glow drawn under a lit line: blurred, and a bit
/// stronger at the top of each breath.
Paint _glowPaint(double strokeWidth, double glow) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = strokeWidth * 2.6
  ..strokeCap = StrokeCap.round
  ..color = AppColors.live.withValues(alpha: 0.12 + 0.22 * glow)
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 + 3 * glow);

/// A round 270° dial with a bright arc (Driven, Charging price).
class _Dial extends StatelessWidget {
  const _Dial({required this.progress, required this.glow});

  final double progress;
  final double glow;

  @override
  Widget build(BuildContext context) {
    // Grows in from 0 when the card appears.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
      duration: AppMotion.slow * 2,
      curve: AppMotion.ease,
      builder: (context, t, _) =>
          CustomPaint(size: const Size(64, 64), painter: _DialPainter(t, glow)),
    );
  }
}

class _DialPainter extends CustomPainter {
  /// The accent when this was drawn: a new accent (Appearance) repaints.
  final Color accent = AppColors.live;

  _DialPainter(this.progress, this.glow);

  final double progress;
  final double glow;

  static const _width = 4.5;

  @override
  void paint(Canvas canvas, Size size) {
    final arc = (Offset.zero & size).deflate(7);
    const start = 135 * math.pi / 180; // bottom-left
    const sweep = 270 * math.pi / 180;
    Paint stroke(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      arc,
      start,
      sweep,
      false,
      stroke(AppColors.textPrimary.withValues(alpha: 0.12)),
    );
    if (progress > 0) {
      canvas.drawArc(
        arc,
        start,
        sweep * progress,
        false,
        _glowPaint(_width, glow),
      );
      canvas.drawArc(
        arc,
        start,
        sweep * progress,
        false,
        stroke(AppColors.live),
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.accent != accent || old.progress != progress || old.glow != glow;
}

/// 25 ticks on an arc (Document): the first [progress] share lit, the
/// rest dim, a dot at the current tick.
class _TickArc extends StatelessWidget {
  const _TickArc({required this.progress, required this.glow});

  final double progress;
  final double glow;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: AppMotion.slow * 2,
      curve: AppMotion.ease,
      builder: (context, t, _) => CustomPaint(
        size: const Size(104, 48),
        painter: _TickArcPainter(t, glow),
      ),
    );
  }
}

class _TickArcPainter extends CustomPainter {
  /// The accent when this was drawn: a new accent (Appearance) repaints.
  final Color accent = AppColors.live;

  _TickArcPainter(this.progress, this.glow);

  final double progress;
  final double glow;

  static const _ticks = 25;
  static const _from = 190 * math.pi / 180; // left, a bit below centre
  static const _to = 350 * math.pi / 180; // right

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height + 4);
    const inner = 36.0, outer = 46.0;
    final lit = (progress * (_ticks - 1)).round();

    for (var i = 0; i < _ticks; i++) {
      final a = _from + (_to - _from) * i / (_ticks - 1);
      final dir = Offset(math.cos(a), math.sin(a));
      final on = i <= lit && progress > 0;
      if (on) {
        canvas.drawLine(
          centre + dir * inner,
          centre + dir * outer,
          _glowPaint(1.6, glow),
        );
      }
      canvas.drawLine(
        centre + dir * inner,
        centre + dir * outer,
        Paint()
          ..color = on
              ? AppColors.live
              : AppColors.textPrimary.withValues(alpha: 0.16)
          ..strokeWidth = i == lit && progress > 0 ? 2.4 : 1.6
          ..strokeCap = StrokeCap.round,
      );
    }
    if (progress > 0) {
      final a = _from + (_to - _from) * lit / (_ticks - 1);
      canvas.drawCircle(
        centre + Offset(math.cos(a), math.sin(a)) * 29,
        2.6,
        Paint()..color = AppColors.textPrimary,
      );
    }
  }

  @override
  bool shouldRepaint(_TickArcPainter old) =>
      old.accent != accent || old.progress != progress || old.glow != glow;
}

/// Small bars (This month): the last charges' kWh, oldest → newest; the
/// newest is lit and glows.
class _MiniBars extends StatelessWidget {
  const _MiniBars({required this.values, required this.glow});

  final List<double> values;
  final double glow;

  static const double _height = 44;
  static const int _slots = 7;

  @override
  Widget build(BuildContext context) {
    final max = values.isEmpty ? 1.0 : values.reduce(math.max);
    return SizedBox(
      height: _height,
      width: 96,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _slots; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              child: Container(
                height: i < values.length
                    ? 6 + (_height - 6) * values[i] / math.max(max, 1)
                    : 6,
                decoration: BoxDecoration(
                  color: i == values.length - 1
                      ? AppColors.live
                      : AppColors.textPrimary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: i == values.length - 1
                      ? [
                          BoxShadow(
                            color: AppColors.live.withValues(
                              alpha: 0.15 + 0.3 * glow,
                            ),
                            blurRadius: 6 + 4 * glow,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
