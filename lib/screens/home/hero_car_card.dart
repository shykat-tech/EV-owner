import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/owner.dart';
import '../../models/vehicle_document.dart';
import '../../providers/asset_manifest_provider.dart';
import '../../providers/badges_provider.dart';
import '../../providers/charging_provider.dart';
import '../../providers/documents_provider.dart';
import '../../providers/streak_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/number_format.dart';
import '../../widgets/car_image.dart';
import '../../widgets/motion.dart';

/// The top of Home (Shykat's reference): a frosted card with a status
/// chip, the car's name and plate, four highlights, and the car from the
/// side on a glowing platform. Two subtle loops: the platform's light
/// breathes, and a faint light sweeps across the card.
///
/// Only our own data (no access to the car): documents, odometer,
/// streak, last charge, next badge.
class HeroCarCard extends ConsumerWidget {
  const HeroCarCard({super.key, required this.owner});

  final Owner owner;

  static const double height = 252;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final car = owner.car;
    final textTheme = Theme.of(context).textTheme;
    final km = ref.watch(drivenKmProvider);
    final streak = ref.watch(streakProvider);
    final sessions = ref.watch(chargingProvider); // newest first
    final next = ref.watch(nextBadgeProvider);
    final status = _DocumentChip.statusOf(ref.watch(documentsProvider));

    // The side view if the app has one (byd_seal_side.webp), else the
    // usual photo.
    final side = car.sideImagePath;
    final hasSide =
        side != null &&
        ref.watch(assetManifestProvider).value?.contains(side) == true;

    final lastCharge = sessions.isEmpty ? null : sessions.first.date;
    final daysSinceCharge = lastCharge == null
        ? null
        : DateTime.now().difference(lastCharge).inDays;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Pressable(
        onTap: () => context.push('/profile/car'),
        pressedScale: 0.98,
        // The border: a gradient rim with a light travelling slowly round
        // it (once every 9 s). The card is built once and passed through
        // as `child`; only the rim repaints.
        child: AmbientLoop(
          duration: const Duration(seconds: 9),
          reverse: false,
          still: 0.12,
          builder: (context, t, card) => CustomPaint(
            foregroundPainter: _GradientBorderPainter(turn: t),
            child: card,
          ),
          child: Container(
            height: height,
            clipBehavior: Clip.antiAlias, // the car runs off the right edge
            decoration: AppShapes.frostedCard(AppRadius.xl),
            child: Stack(
              children: [
                // The car on its platform, top right beside the name, partly
                // off the card. The platform's middle sits under the wheels.
                const Positioned(
                  right: -64,
                  top: 100,
                  width: 216,
                  height: 38,
                  child: _Platform(),
                ),
                Positioned(
                  right: -72,
                  top: 30,
                  width: 220,
                  height: 102,
                  child: CarImage(
                    imagePath: hasSide ? side : car.imagePath,
                    colour: car.colour,
                    colourName: car.colourName,
                  ),
                ),
                // A faint diagonal light sweeping across every few seconds.
                const Positioned.fill(
                  child: IgnorePointer(child: _LightSweep()),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DocumentChip(status: status),
                      const SizedBox(height: AppSpacing.sm + 2),
                      // Text block on the left; the car has the right side.
                      FractionallySizedBox(
                        widthFactor: 0.5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              car.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleLarge,
                            ),
                            Text(
                              car.plate?.toString() ?? car.colourName,
                              maxLines: 2, // a long plate wraps, never hides
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // A hairline, then four highlights, two by two.
                      const Divider(),
                      const SizedBox(height: AppSpacing.sm + 2),
                      Row(
                        children: [
                          Expanded(
                            child: _Highlight(
                              icon: AppIcons.speed,
                              caption: 'ODOMETER',
                              value: '${formatNumber(km)} km',
                            ),
                          ),
                          Expanded(
                            child: _Highlight(
                              icon: AppIcons.streakFill,
                              caption: 'STREAK',
                              value: streak.current == 1
                                  ? '1 day'
                                  : '${streak.current} days',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 2),
                      Row(
                        children: [
                          Expanded(
                            child: _Highlight(
                              icon: AppIcons.chargingFill,
                              caption: 'LAST CHARGE',
                              value: switch (daysSinceCharge) {
                                null => 'Not yet',
                                0 => 'Today',
                                1 => 'Yesterday',
                                final d => '$d days ago',
                              },
                            ),
                          ),
                          Expanded(
                            child: _Highlight(
                              icon: AppIcons.badge,
                              caption: 'NEXT BADGE',
                              // The badge itself: "25K km", "3 years".
                              value: next == null
                                  ? 'All earned'
                                  : '${next.badge.engraving} '
                                        '${next.badge.unit.toLowerCase()}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// How the owner's documents stand, for the chip.
enum _DocState { none, valid, dueSoon, expired }

/// The status capsule in the top-left corner, with a softly pulsing dot:
/// "DOCUMENTS VALID", "TAX TOKEN DUE IN 12 D"…
class _DocumentChip extends StatelessWidget {
  const _DocumentChip({required this.status});

  final ({_DocState state, String text}) status;

  /// The most urgent document decides (the list is soonest first).
  static ({_DocState state, String text}) statusOf(
    List<VehicleDocument> documents,
  ) {
    if (documents.isEmpty) {
      return (state: _DocState.none, text: 'ADD YOUR DOCUMENTS');
    }
    final today = DateTime.now();
    final first = documents.first;
    return switch (first.status(today)) {
      DocumentStatus.valid => (state: _DocState.valid, text: 'DOCUMENTS VALID'),
      DocumentStatus.dueSoon => (
        state: _DocState.dueSoon,
        text:
            '${first.type.label.toUpperCase()} DUE IN '
            '${first.daysLeft(today)} D',
      ),
      DocumentStatus.expired => (
        state: _DocState.expired,
        text: '${first.type.label.toUpperCase()} EXPIRED',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    // Blue = all good (live); white = needs attention (no red: SOS only).
    final colour = status.state == _DocState.valid
        ? AppColors.accentBlue
        : AppColors.textPrimary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: ShapeDecoration(
        color: colour.withValues(alpha: 0.12),
        shape: StadiumBorder(
          side: BorderSide(color: colour.withValues(alpha: 0.35), width: 0.8),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The dot breathes: its glow grows and fades every 2.4 s.
          AmbientLoop(
            duration: const Duration(milliseconds: 1200),
            builder: (context, t, _) => Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colour,
                boxShadow: [
                  BoxShadow(
                    color: colour.withValues(alpha: 0.25 + 0.45 * t),
                    blurRadius: 3 + 5 * t,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Text(
            status.text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colour,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// A caption in small capitals over a value, with an icon before both.
class _Highlight extends StatelessWidget {
  const _Highlight({
    required this.icon,
    required this.caption,
    required this.value,
  });

  final IconData icon;
  final String caption;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // The icon sits on the caption's line (top), not between the lines.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textTertiary,
                  letterSpacing: 1,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The turntable under the car: an ellipse of light, its glow breathing
/// slowly (every ~8 s).
class _Platform extends StatelessWidget {
  const _Platform();

  @override
  Widget build(BuildContext context) {
    return AmbientLoop(
      duration: const Duration(seconds: 4),
      builder: (context, t, _) =>
          CustomPaint(painter: _PlatformPainter(glow: t)),
    );
  }
}

class _PlatformPainter extends CustomPainter {
  _PlatformPainter({required this.glow});

  /// 0 → 1: how bright the light is right now.
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = Offset.zero & size;
    // 1. The soft pool of light on the floor.
    canvas.drawOval(
      oval.deflate(size.height * 0.1),
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.pill.withValues(alpha: 0.10 + 0.10 * glow),
            AppColors.pill.withValues(alpha: 0),
          ],
        ).createShader(oval),
    );
    // 2. The glowing rim: blurred underneath, a crisp line on top.
    final rim = oval.deflate(size.height * 0.18);
    canvas.drawOval(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = AppColors.pill.withValues(alpha: 0.18 + 0.22 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawOval(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.pill.withValues(alpha: 0.45 + 0.3 * glow),
    );
  }

  @override
  bool shouldRepaint(_PlatformPainter old) => old.glow != glow;
}

/// A very faint diagonal band of light crossing the card, once every
/// 6 seconds (most of that time it's off the card, so it feels rare).
class _LightSweep extends StatelessWidget {
  const _LightSweep();

  @override
  Widget build(BuildContext context) {
    return AmbientLoop(
      duration: const Duration(seconds: 6),
      reverse: false,
      still: -1, // "Remove animations": parked off the card
      builder: (context, t, _) {
        // Moves from -1.5 (off left) to 3.5: crosses the card in the
        // first ~40% of the loop, then rests off to the right.
        final x = -1.5 + 5 * t;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(x - 0.6, -1),
              end: Alignment(x + 0.6, 1),
              colors: [
                AppColors.pill.withValues(alpha: 0),
                AppColors.pill.withValues(alpha: 0.06),
                AppColors.pill.withValues(alpha: 0),
              ],
              stops: const [0.35, 0.5, 0.65],
            ),
          ),
        );
      },
    );
  }
}

/// The hero card's rim: a fixed gradient (bright top-left, a blue tint,
/// fading bottom-right) plus a short arc of light that travels round
/// the card as [turn] goes 0 → 1.
class _GradientBorderPainter extends CustomPainter {
  _GradientBorderPainter({required this.turn});

  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // The same continuous-corner shape as the card, half a stroke inside.
    final path = AppShapes.continuous(AppRadius.xl)
        .getOuterPath(rect.deflate(0.6));

    // 1. The fixed gradient rim.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.pill.withValues(alpha: 0.32),
            AppColors.accentBlue.withValues(alpha: 0.22),
            AppColors.pill.withValues(alpha: 0.05),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );

    // 2. The travelling light: a sweep gradient turned by [turn].
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = SweepGradient(
          colors: [
            AppColors.accentBlue.withValues(alpha: 0),
            AppColors.accentBlue.withValues(alpha: 0.75),
            AppColors.pill.withValues(alpha: 0.85),
            AppColors.accentBlue.withValues(alpha: 0),
            AppColors.accentBlue.withValues(alpha: 0),
          ],
          stops: const [0, 0.07, 0.11, 0.2, 1],
          transform: GradientRotation(turn * 2 * math.pi),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GradientBorderPainter old) => old.turn != turn;
}
