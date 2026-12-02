import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/club_badge.dart';
import '../theme/app_colors.dart';

/// A badge as a medal: hexagonal for years, round for distance and streaks.
///
/// - Unlocked: a polished silver rim around a deep graphite face, the
///   number engraved in silver, and a soft light ([sheen]) across it.
/// - Locked: a dim graphite medal, the number faint, and a silver
///   progress line running round the edge.
///
/// Drawn in code with a [CustomPainter] (like drawing on a `<canvas>`),
/// so it's sharp at any size and needs no image files.
class BadgeMedal extends StatelessWidget {
  const BadgeMedal({
    super.key,
    required this.badge,
    required this.unlocked,
    this.progress = 0,
    this.size = 72,
    this.sheen = 0.2,
    this.backText,
  });

  final ClubBadge badge;
  final bool unlocked;

  /// 0 → 1: how much of the progress line to draw (locked only).
  final double progress;

  final double size;

  /// Where the light band sits, 0 (top left) → 1 (bottom right).
  /// Outside 0–1 it's off the medal.
  final double sheen;

  /// Set → draw the medal's back: plain metal with this text engraved.
  final String? backText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final back = backText;

    // The engraving: big number + small unit, or the back's text.
    final Widget engraving = back != null
        ? Text(
            back,
            textAlign: TextAlign.center,
            style: textTheme.labelLarge?.copyWith(
              letterSpacing: 2,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                badge.engraving,
                style: textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1,
                  height: 1,
                ),
              ),
              Text(
                badge.unit,
                style: textTheme.labelSmall?.copyWith(
                  letterSpacing: 2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          );

    return Semantics(
      label: '${badge.title}, ${unlocked ? 'earned' : 'locked'}',
      // Read the label only, not "1K, KM" from the engraving as well.
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _MedalPainter(
            kind: badge.kind,
            unlocked: unlocked || back != null,
            progress: progress,
            sheen: sheen,
          ),
          child: Padding(
            padding: EdgeInsets.all(size * 0.24),
            // FittedBox: shrinks the text to fit, so the same widget
            // works at 56 px (lists) and 220 px (details).
            child: FittedBox(
              child: unlocked || back != null
                  // ShaderMask paints the text with a gradient: brushed
                  // silver lettering.
                  ? ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppColors.silverLight, AppColors.silverMid],
                      ).createShader(bounds),
                      child: engraving,
                    )
                  : DefaultTextStyle.merge(
                      style: const TextStyle(color: AppColors.textTertiary),
                      child: engraving,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MedalPainter extends CustomPainter {
  _MedalPainter({
    required this.kind,
    required this.unlocked,
    required this.progress,
    required this.sheen,
  });

  final BadgeKind kind;
  final bool unlocked;
  final double progress;
  final double sheen;

  /// The medal's outline inside [rect]: a circle, or a hexagon with
  /// rounded corners (point at the top).
  Path _shape(Rect rect) {
    if (kind != BadgeKind.years) {
      // addArc from the top (-90°), so the progress line starts at 12 o'clock.
      return Path()..addArc(rect, -math.pi / 2, math.pi * 2 - 0.0001);
    }
    final center = rect.center;
    final radius = rect.width / 2;
    final corners = [
      for (var i = 0; i < 6; i++)
        center + Offset.fromDirection(-math.pi / 2 + i * math.pi / 3, radius),
    ];
    // Each corner is cut short and joined with a curve (rounded corner).
    final round = radius * 0.18;
    final path = Path();
    for (var i = 0; i <= 6; i++) {
      final previous = corners[(i + 5) % 6];
      final corner = corners[i % 6];
      final next = corners[(i + 1) % 6];
      final before = corner + _towards(corner, previous, round);
      final after = corner + _towards(corner, next, round);
      if (i == 0) {
        path.moveTo(after.dx, after.dy);
      } else {
        path.lineTo(before.dx, before.dy);
        path.quadraticBezierTo(corner.dx, corner.dy, after.dx, after.dy);
      }
    }
    return path..close();
  }

  /// An arrow [length] long from [from] in the direction of [to].
  Offset _towards(Offset from, Offset to, double length) {
    final direction = to - from;
    return direction / direction.distance * length;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size; // the whole square
    final s = size.width;

    if (!unlocked) {
      _paintLocked(canvas, full, s);
      return;
    }

    final outer = _shape(full.deflate(s * 0.02));
    final face = _shape(full.deflate(s * 0.09));

    // 1. A soft shadow under the medal.
    canvas.drawShadow(outer, AppColors.shadow, s * 0.05, false);

    // 2. The rim: polished silver, light from the top left.
    canvas.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.silverLight,
            AppColors.silverMid,
            AppColors.silverLight,
            AppColors.silverDark,
          ],
          stops: [0, 0.45, 0.6, 1],
        ).createShader(full),
    );

    // 3. The face: deep graphite, a little lighter at the top left.
    canvas.drawPath(
      face,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 0.9,
          colors: [AppColors.surfaceHighest, AppColors.background],
        ).createShader(full),
    );
    // A thin bright line where face meets rim (a bevel).
    canvas.drawPath(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, s * 0.006)
        ..color = AppColors.metalSheen,
    );

    // 4. The sheen: a soft white band, only inside the medal (clipPath).
    if (sheen > -0.3 && sheen < 1.3) {
      canvas.save();
      canvas.clipPath(outer);
      double at(double offset) => (sheen + offset).clamp(0.0, 1.0);
      canvas.drawRect(
        full,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.pill.withValues(alpha: 0),
              AppColors.pill.withValues(alpha: 0.28),
              AppColors.pill.withValues(alpha: 0),
            ],
            stops: [at(-0.15), at(0), at(0.15)],
          ).createShader(full),
      );
      canvas.restore();
    }
  }

  void _paintLocked(Canvas canvas, Rect full, double s) {
    final stroke = math.max(2.0, s * 0.035);
    // The outline sits half a stroke inside, so it isn't cut off.
    final outline = _shape(full.deflate(stroke / 2 + s * 0.02));

    canvas.drawPath(outline, Paint()..color = AppColors.surfaceHigh);
    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.surfaceHighest,
    );

    if (progress <= 0) return;
    // The progress line: the first part of the outline, measured along it.
    // computeMetrics() walks the path; extractPath cuts a piece of it.
    final metric = outline.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = AppColors.accentBlue,
    );
  }

  /// Repaint only when something that changes the picture changed.
  @override
  bool shouldRepaint(_MedalPainter old) =>
      old.unlocked != unlocked ||
      old.progress != progress ||
      old.sheen != sheen ||
      old.kind != kind;
}

/// A big medal you can spin with your finger, like a real coin: drag
/// sideways, let go, and a spring brings it back to face you. The back
/// shows [backText]. With [introSpin] it spins in once when it appears.
class SpinnableMedal extends StatefulWidget {
  const SpinnableMedal({
    super.key,
    required this.progress,
    this.size = 220,
    this.backText = 'EV CLUB',
    this.introSpin = true,
  });

  final BadgeProgress progress;
  final double size;
  final String backText;
  final bool introSpin;

  @override
  State<SpinnableMedal> createState() => _SpinnableMedalState();
}

class _SpinnableMedalState extends State<SpinnableMedal>
    with SingleTickerProviderStateMixin {
  // .unbounded: the value is the angle in radians, any number (not 0–1).
  late final AnimationController _angle = AnimationController.unbounded(
    vsync: this,
  );
  bool _started = false;
  int _lastHalfTurn = 0; // for a haptic tick every half turn

  // A spring with a little bounce: stiffness = how hard it pulls,
  // damping = how quickly it calms down.
  static const _spring = SpringDescription(mass: 1, stiffness: 70, damping: 13);

  @override
  void initState() {
    super.initState();
    _angle.addListener(_tick);
  }

  // didChangeDependencies runs after initState, when MediaQuery can be
  // read (to respect "Remove animations").
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.introSpin && !MediaQuery.disableAnimationsOf(context)) {
      _angle.value = -math.pi * 2; // one full turn back…
      _settleAt(0, velocity: 0); // …and spring to the front
    }
  }

  @override
  void dispose() {
    _angle.dispose();
    super.dispose();
  }

  void _tick() {
    final halfTurn = (_angle.value / math.pi).floor();
    if (halfTurn != _lastHalfTurn) {
      _lastHalfTurn = halfTurn;
      HapticFeedback.selectionClick();
    }
  }

  /// Animates to [target] with real spring physics, starting at the
  /// finger's speed: it feels thrown, not "played".
  void _settleAt(double target, {required double velocity}) {
    _angle.animateWith(
      SpringSimulation(_spring, _angle.value, target, velocity),
    );
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _angle.stop();
    // Dragging the medal's width turns it half a turn.
    _angle.value += details.delta.dx / widget.size * math.pi;
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity =
        details.velocity.pixelsPerSecond.dx / widget.size * math.pi;
    // Where it would coast to, rounded to the nearest full turn (front).
    final coast = _angle.value + velocity * 0.25;
    final fullTurn = math.pi * 2;
    _settleAt((coast / fullTurn).round() * fullTurn, velocity: velocity);
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress;

    return GestureDetector(
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      child: AnimatedBuilder(
        animation: _angle,
        builder: (context, _) {
          final angle = _angle.value;
          // cos < 0: we're looking at the back.
          final showBack = math.cos(angle) < 0;
          // The light slides across as the medal turns.
          final sheen = 0.2 + 0.6 * (0.5 - 0.5 * math.cos(angle));

          final Widget medal = BadgeMedal(
            badge: progress.badge,
            unlocked: progress.isUnlocked,
            progress: progress.progress,
            size: widget.size,
            sheen: sheen,
            backText: showBack ? widget.backText : null,
          );

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015) // perspective
              ..rotateY(angle),
            // The back is drawn mirrored by the turn; flip it again so its
            // text reads the right way round.
            child: showBack ? Transform.flip(flipX: true, child: medal) : medal,
          );
        },
      ),
    );
  }
}
