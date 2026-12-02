import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../models/club_badge.dart';
import '../theme/app_colors.dart';
import '../theme/badge_tiers.dart';
import '../utils/haptics.dart';

/// A badge as a medal. The SHAPE tells the family (hexagon = years,
/// round = distance and streaks); the COLOUR and EMBLEM tell the stage
/// ([BadgeTier]): Bronze ★, Silver ★, Gold ♛, Royal ♛, Diamond ◆.
///
/// - Unlocked: a polished rim in the stage's metal, a deep face tinted
///   with it, the emblem glowing in the middle, the value ("1K KM")
///   below, and a soft light ([sheen]) across it.
/// - Locked: graphite, the emblem faint, and a light-blue progress line
///   running round the edge.
///
/// Drawn in code with [CustomPainter]s (like drawing on a `<canvas>`),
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

  /// "1K KM", "2 YEARS", "30 DAYS": the value under the emblem.
  String get _value => '${badge.engraving} ${badge.unit}';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final back = backText;
    final lit = unlocked || back != null;
    final colours = lit ? TierColors.of(badge.tier) : TierColors.locked;

    // Text painted with the stage's metal (ShaderMask: text as a mask
    // over a gradient), or plain grey when locked.
    Widget metal(Widget child) => lit
        ? ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colours.light, colours.mid],
            ).createShader(bounds),
            child: child,
          )
        : DefaultTextStyle.merge(
            style: const TextStyle(color: AppColors.textTertiary),
            child: child,
          );

    final Widget content = back != null
        ? metal(
            Text(
              back,
              textAlign: TextAlign.center,
              style: textTheme.labelLarge?.copyWith(
                letterSpacing: 2,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(
                size: const Size(44, 38),
                painter: EmblemPainter(
                  emblem: badge.tier.emblem,
                  colours: colours,
                  glow: lit,
                ),
              ),
              const SizedBox(height: 5),
              metal(
                Text(
                  _value,
                  style: textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );

    return Semantics(
      label:
          '${badge.title}, ${badge.tier.label}, '
          '${unlocked ? 'earned' : 'locked'}',
      // Read the label only, not the engraving as well.
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _MedalPainter(
            kind: badge.kind,
            colours: colours,
            unlocked: lit,
            progress: progress,
            sheen: sheen,
          ),
          child: Padding(
            padding: EdgeInsets.all(size * 0.22),
            // FittedBox: shrinks it all to fit, so the same widget works
            // at 52 px (lists) and 220 px (details).
            child: FittedBox(child: content),
          ),
        ),
      ),
    );
  }
}

/// Draws a star, a crown or a diamond in a box, filled with the stage's
/// metal and (with [glow]) a soft halo underneath. Coordinates are
/// fractions of the box (0 → 1), so any size works.
class EmblemPainter extends CustomPainter {
  EmblemPainter({
    required this.emblem,
    required this.colours,
    required this.glow,
  });

  final BadgeEmblem emblem;
  final TierColors colours;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(double x, double y) => Offset(x * size.width, y * size.height);
    final shape = switch (emblem) {
      BadgeEmblem.star => _star(size),
      BadgeEmblem.crown => _crown(at),
      BadgeEmblem.diamond => _diamond(at),
    };
    final box = Offset.zero & size;

    if (glow) {
      canvas.drawPath(
        shape,
        Paint()
          ..color = colours.glow.withValues(alpha: 0.55)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            size.shortestSide * 0.12,
          ),
      );
    }
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colours.light, colours.mid],
        ).createShader(box),
    );
    // A fine dark edge and facet lines: depth, like cut metal or a gem.
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.03
      ..strokeJoin = StrokeJoin.round
      ..color = colours.dark.withValues(alpha: 0.55);
    canvas.drawPath(shape, line);
    if (emblem == BadgeEmblem.diamond) {
      canvas.drawLine(at(0.18, 0.34), at(0.82, 0.34), line);
      canvas.drawLine(at(0.36, 0.12), at(0.5, 0.88), line);
      canvas.drawLine(at(0.64, 0.12), at(0.5, 0.88), line);
    }
    if (emblem == BadgeEmblem.crown) {
      canvas.drawLine(at(0.16, 0.7), at(0.84, 0.7), line);
    }
  }

  /// A five-pointed star, point up.
  Path _star(Size size) {
    final centre = Offset(size.width / 2, size.height * 0.53);
    final outer = size.shortestSide * 0.5;
    final inner = outer * 0.45;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = centre + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  /// A crown: three points with a jewel on each, over a band.
  Path _crown(Offset Function(double, double) at) {
    final path = Path()
      ..moveTo(at(0.14, 0.86).dx, at(0.14, 0.86).dy)
      ..lineTo(at(0.08, 0.3).dx, at(0.08, 0.3).dy)
      ..lineTo(at(0.32, 0.52).dx, at(0.32, 0.52).dy)
      ..lineTo(at(0.5, 0.16).dx, at(0.5, 0.16).dy)
      ..lineTo(at(0.68, 0.52).dx, at(0.68, 0.52).dy)
      ..lineTo(at(0.92, 0.3).dx, at(0.92, 0.3).dy)
      ..lineTo(at(0.86, 0.86).dx, at(0.86, 0.86).dy)
      ..close();
    final jewel = (at(1, 1).dx) * 0.06;
    for (final tip in [at(0.08, 0.26), at(0.5, 0.11), at(0.92, 0.26)]) {
      path.addOval(Rect.fromCircle(center: tip, radius: jewel));
    }
    return path;
  }

  /// A cut gem: a flat table on top, a point at the bottom.
  Path _diamond(Offset Function(double, double) at) {
    return Path()
      ..moveTo(at(0.36, 0.12).dx, at(0.36, 0.12).dy)
      ..lineTo(at(0.64, 0.12).dx, at(0.64, 0.12).dy)
      ..lineTo(at(0.82, 0.34).dx, at(0.82, 0.34).dy)
      ..lineTo(at(0.5, 0.88).dx, at(0.5, 0.88).dy)
      ..lineTo(at(0.18, 0.34).dx, at(0.18, 0.34).dy)
      ..close();
  }

  @override
  bool shouldRepaint(EmblemPainter old) =>
      old.emblem != emblem || old.colours != colours || old.glow != glow;
}

class _MedalPainter extends CustomPainter {
  /// The accent when this was drawn: a new accent (Appearance) repaints.
  final Color accent = AppColors.live;

  _MedalPainter({
    required this.kind,
    required this.colours,
    required this.unlocked,
    required this.progress,
    required this.sheen,
  });

  final BadgeKind kind;
  final TierColors colours;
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

    // 2. The rim: polished metal in the stage's colour, lit from the
    //    top left.
    canvas.drawPath(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colours.light, colours.mid, colours.light, colours.dark],
          stops: const [0, 0.45, 0.6, 1],
        ).createShader(full),
    );

    // 3. The face: deep, tinted with the stage's dark tone, a little
    //    lighter at the top left.
    canvas.drawPath(
      face,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 0.95,
          colors: [
            Color.lerp(colours.dark, AppColors.background, 0.25)!,
            AppColors.background,
          ],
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
        ..color = AppColors.live,
    );
  }

  /// Repaint only when something that changes the picture changed.
  @override
  bool shouldRepaint(_MedalPainter old) =>
      old.accent != accent ||
      old.unlocked != unlocked ||
      old.colours != colours ||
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
      Haptics.selectionClick();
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
