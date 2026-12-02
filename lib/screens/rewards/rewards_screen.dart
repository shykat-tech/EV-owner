import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/club_badge.dart';
import '../../providers/badges_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/streak_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/number_format.dart';
import '../../theme/badge_tiers.dart';
import '../../widgets/badge_medal.dart';
import '../../widgets/motion.dart';
import '../../widgets/odometer_sheet.dart';
import '../../widgets/section_label.dart';
import '../../widgets/streak_views.dart';
import 'streak_screen.dart';

/// The Rewards tab: the next badge, km and years, every medal (earned and
/// locked) and the partner rewards that come with them.
class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  static const path = '/rewards';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    if (owner == null) return const SizedBox.shrink();

    final badges = ref.watch(badgesProvider);
    final next = ref.watch(nextBadgeProvider);
    final km = ref.watch(drivenKmProvider);
    final distance = [
      for (final b in badges)
        if (b.badge.kind == BadgeKind.distance) b,
    ];
    final years = [
      for (final b in badges)
        if (b.badge.kind == BadgeKind.years) b,
    ];
    final streakBadges = [
      for (final b in badges)
        if (b.badge.kind == BadgeKind.streak) b,
    ];
    // Rewards: the ones ready to use first (newest first), then the
    // locked ones, closest to unlocking first.
    final ready = [
      for (final b in badges)
        if (b.badge.reward != null && b.isUnlocked) b,
    ]..sort((a, b) => b.unlockedAt!.compareTo(a.unlockedAt!));
    final locked = [
      for (final b in badges)
        if (b.badge.reward != null && !b.isUnlocked) b,
    ]..sort((a, b) => b.progress.compareTo(a.progress));
    // Whole years with the car: the first year badge's `current` is the
    // years as a fraction (1.7), floor() → 1.
    final fullYears = years.isEmpty ? 0 : years.first.current.floor();

    return Scaffold(
      appBar: AppBar(title: const Text('Rewards')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          _LevelCard(badges: badges),
          const SizedBox(height: AppSpacing.sm),
          const _TierLegend(),
          const SizedBox(height: AppSpacing.lg),
          const _StreakCard(),
          const SizedBox(height: AppSpacing.md),
          if (next != null) _NextUp(next: next),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _StatTile(value: formatNumber(km), unit: 'km driven'),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatTile(
                  value: '$fullYears',
                  unit: fullYears == 1
                      ? 'year with your ${owner.car.model}'
                      : 'years with your ${owner.car.model}',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _OdometerButton(km: km),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Distance'),
          _MedalGrid(badges: distance),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Years with your car'),
          _MedalGrid(badges: years),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Streak'),
          _MedalGrid(badges: streakBadges),
          const SizedBox(height: AppSpacing.lg),
          SectionLabel(
            ready.isEmpty
                ? 'Your rewards'
                : 'Your rewards · ${ready.length} ready',
          ),
          for (final badge in [...ready, ...locked])
            _RewardTicket(progress: badge),
        ]),
      ),
    );
  }
}

/// "Your level": the highest stage among your earned badges, its emblem
/// large and glowing (breathing slowly), how many badges you have, and
/// what unlocks the next stage.
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.badges});

  final List<BadgeProgress> badges;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final earned = [
      for (final b in badges)
        if (b.isUnlocked) b,
    ];

    // The highest stage earned (enum values are in order: index works).
    BadgeTier? level;
    for (final b in earned) {
      if (level == null || b.badge.tier.index > level.index) {
        level = b.badge.tier;
      }
    }
    // The next stage, and the locked badge of it you're closest to.
    final nextTier = level == null
        ? BadgeTier.bronze
        : (level == BadgeTier.diamond
              ? null
              : BadgeTier.values[level.index + 1]);
    BadgeProgress? unlocks;
    for (final b in badges) {
      if (b.isUnlocked || b.badge.tier != nextTier) continue;
      if (unlocks == null || b.progress > unlocks.progress) unlocks = b;
    }

    final colours = level == null ? TierColors.locked : TierColors.of(level);
    final emblem = (level ?? BadgeTier.bronze).emblem;

    return Container(
      clipBehavior: Clip.antiAlias, // keeps the light sweep inside
      decoration: ShapeDecoration(
        // Frosted, with a soft wash of the level's colour from the left.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colours.glow.withValues(alpha: 0.16), AppColors.cardBottom],
        ),
        shape: AppShapes.continuous(
          AppRadius.xl,
          side: BorderSide(
            color: colours.mid.withValues(alpha: 0.45),
            width: 0.8,
          ),
        ),
      ),
      child: Stack(
        children: [
          // A faint light crossing the card every 7 s.
          const Positioned.fill(
            child: IgnorePointer(
              child: LightSweep(duration: Duration(seconds: 7)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                _LevelEmblem(
                  emblem: emblem,
                  colours: colours,
                  lit: level != null,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'YOUR LEVEL',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textTertiary,
                          letterSpacing: 1.6,
                        ),
                      ),
                      Text(
                        level == null ? 'Starter' : level.label,
                        style: textTheme.headlineSmall?.copyWith(
                          color: colours.light,
                        ),
                      ),
                      Text(
                        '${earned.length} of ${badges.length} badges',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (nextTier != null && unlocks != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Next: ${nextTier.label} · ${unlocks.badge.title}, '
                          '${_lowerFirst(unlocks.describe())}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The level's emblem, animated softly: it floats up and down, its
/// glow breathes, and a short arc of light turns round its ring.
class _LevelEmblem extends StatelessWidget {
  const _LevelEmblem({
    required this.emblem,
    required this.colours,
    required this.lit,
  });

  final BadgeEmblem emblem;
  final TierColors colours;
  final bool lit;

  static const double _size = 80;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The ring, with an arc of light turning once every 7 s.
          AmbientLoop(
            duration: const Duration(seconds: 7),
            reverse: false,
            still: 0.1,
            builder: (context, turn, _) => CustomPaint(
              size: const Size.square(_size),
              painter: _RingPainter(colours: colours, turn: turn, lit: lit),
            ),
          ),
          // The disc and its breathing glow, the emblem floating on it.
          AmbientLoop(
            duration: const Duration(seconds: 3),
            builder: (context, t, _) => Container(
              width: _size - 10,
              height: _size - 10,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.background.withValues(alpha: 0.5),
                boxShadow: lit
                    ? [
                        BoxShadow(
                          color: colours.glow.withValues(alpha: 0.16 + 0.2 * t),
                          blurRadius: 16 + 12 * t,
                        ),
                      ]
                    : null,
              ),
              // Floats: 3 px up and down with the breath.
              child: Transform.translate(
                offset: Offset(0, 2 - 4 * t),
                child: CustomPaint(
                  size: const Size(40, 34),
                  painter: EmblemPainter(
                    emblem: emblem,
                    colours: colours,
                    glow: lit,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A thin ring in the level's metal, and a short bright arc (a sweep
/// gradient) turned by [turn].
class _RingPainter extends CustomPainter {
  _RingPainter({required this.colours, required this.turn, required this.lit});

  final TierColors colours;
  final double turn;
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1.5);
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = colours.mid.withValues(alpha: 0.45),
    );
    if (!lit) return;
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [
            colours.light.withValues(alpha: 0),
            colours.light.withValues(alpha: 0.9),
            colours.light.withValues(alpha: 0),
            colours.light.withValues(alpha: 0),
          ],
          stops: const [0, 0.1, 0.22, 1],
          transform: GradientRotation(turn * 2 * math.pi),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.turn != turn || old.colours != colours || old.lit != lit;
}

/// "Unlocks Oct 2027" → "unlocks Oct 2027" (it's mid-sentence here).
String _lowerFirst(String text) =>
    text.isEmpty ? text : text[0].toLowerCase() + text.substring(1);

/// The five stages in a row: emblem + name, so the colours explain
/// themselves.
class _TierLegend extends StatelessWidget {
  const _TierLegend();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: AppColors.textSecondary);
    // Wrap: one line when it fits, a second line on narrow phones or
    // with large text (instead of overflowing).
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        for (final tier in BadgeTier.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(
                size: const Size(14, 12),
                painter: EmblemPainter(
                  emblem: tier.emblem,
                  colours: TierColors.of(tier),
                  glow: false,
                ),
              ),
              const SizedBox(width: 4),
              Text(tier.label, style: style),
            ],
          ),
      ],
    );
  }
}

/// The daily streak: the number, the best, this week's dots, and
/// "Log today" until today counts. Tap → the Streak screen.
class _StreakCard extends ConsumerWidget {
  const _StreakCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider);
    final textTheme = Theme.of(context).textTheme;

    return Pressable(
      onTap: () => context.go(StreakScreen.path),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: AppShapes.frostedCard(),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${streak.current}',
                  style: textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w400,
                    height: 1,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('day streak', style: textTheme.titleSmall),
                      Text(
                        'Best ${streak.best}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (streak.todayDone)
                  Row(
                    children: [
                      const Icon(
                        AppIcons.check,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Today',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  )
                else
                  FilledButton(
                    onPressed: () =>
                        showOdometerSheet(context, title: 'Log today’s drive'),
                    child: const Text('Log today'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            StreakWeekStrip(days: streak.week),
          ],
        ),
      ),
    );
  }
}

/// The badge to chase next, large, with its progress line.
class _NextUp extends StatelessWidget {
  const _NextUp({required this.next});

  final BadgeProgress next;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Pressable(
      onTap: () => context.go('$_detailsBase/${next.badge.id}'),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.md),
          BadgeMedal(
            badge: next.badge,
            unlocked: false,
            progress: next.progress,
            size: 148,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'NEXT UP',
            style: textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(next.badge.title, style: textTheme.headlineMedium),
          Text(
            next.describe(),
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

const _detailsBase = '${RewardsScreen.path}/badge';

/// A big number and what it counts, on a plain tile.
class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.unit});

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppShapes.frostedCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w400,
            ),
          ),
          Text(
            unit,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Medals in rows of three: medal, title, and earned date or what's left.
class _MedalGrid extends StatelessWidget {
  const _MedalGrid({required this.badges});

  final List<BadgeProgress> badges;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    // GridView inside a ListView: shrinkWrap (only as tall as its
    // content) and no scrolling of its own (the page scrolls).
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.sm,
      childAspectRatio: 0.62, // taller than wide: medal + two lines
      children: [
        for (final badge in badges)
          Pressable(
            onTap: () => context.go('$_detailsBase/${badge.badge.id}'),
            child: Column(
              children: [
                BadgeMedal(
                  badge: badge.badge,
                  unlocked: badge.isUnlocked,
                  progress: badge.progress,
                  size: 80,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  badge.badge.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: badge.isUnlocked ? null : colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  badge.describe(),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// "Update odometer": a prominent glass capsule with the current reading.
/// Opens the odometer sheet right here (no trip to My Vehicle).
class _OdometerButton extends StatelessWidget {
  const _OdometerButton({required this.km});

  final double km;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Pressable(
      onTap: () => showOdometerSheet(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.accentBlue.withValues(alpha: 0.16),
              AppColors.accentBlue.withValues(alpha: 0.04),
            ],
          ),
          shape: StadiumBorder(
            side: BorderSide(
              color: AppColors.accentBlue.withValues(alpha: 0.4),
              width: 0.8,
            ),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentBlue.withValues(alpha: 0.18),
              ),
              child: const Icon(
                AppIcons.speed,
                size: 20,
                color: AppColors.accentBlue,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Update odometer', style: textTheme.titleSmall),
                  Text(
                    'Now ${formatNumber(km)} km',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(AppIcons.add, size: 20, color: AppColors.accentBlue),
          ],
        ),
      ),
    );
  }
}

/// One partner reward as a ticket: a stub in the badge's stage colour
/// with its emblem, a dashed tear line with notches, then the partner,
/// the offer, and its state: "Ready" with a QR button, or the progress
/// still needed. Ready → the QR pass; locked → the badge.
class _RewardTicket extends StatelessWidget {
  const _RewardTicket({required this.progress});

  final BadgeProgress progress;

  static const double _stub = 78;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badge = progress.badge;
    final reward = badge.reward!;
    final ready = progress.isUnlocked;
    final colours = ready ? TierColors.of(badge.tier) : TierColors.locked;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: Pressable(
        onTap: () => context.go(
          ready
              ? '$_detailsBase/${badge.id}/pass'
              : '$_detailsBase/${badge.id}',
        ),
        pressedScale: 0.98,
        child: CustomPaint(
          painter: _TicketPainter(colours: colours, ready: ready, stub: _stub),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The stub: the stage's emblem and name.
                SizedBox(
                  width: _stub,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(32, 28),
                        painter: EmblemPainter(
                          emblem: badge.tier.emblem,
                          colours: colours,
                          glow: ready,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        badge.tier.label.toUpperCase(),
                        style: textTheme.labelSmall?.copyWith(
                          color: ready ? colours.light : AppColors.textTertiary,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reward.partnerName.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textTertiary,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          reward.offer,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            color: ready ? null : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (ready)
                          Row(
                            children: [
                              const _ReadyChip(),
                              const Spacer(),
                              const Icon(
                                AppIcons.qrCode,
                                size: 18,
                                color: AppColors.textPrimary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text('Show QR', style: textTheme.labelMedium),
                            ],
                          )
                        else ...[
                          // How close: a thin bar and what's left.
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: LinearProgressIndicator(
                              value: progress.progress,
                              minHeight: 3,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs + 2),
                          Row(
                            children: [
                              const Icon(
                                AppIcons.lock,
                                size: 12,
                                color: AppColors.textTertiary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  '${badge.title} · ${progress.describe()}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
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

/// "● READY": the light-blue capsule on a reward you can use now.
class _ReadyChip extends StatelessWidget {
  const _ReadyChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: ShapeDecoration(
        color: AppColors.accentBlue.withValues(alpha: 0.14),
        shape: StadiumBorder(
          side: BorderSide(
            color: AppColors.accentBlue.withValues(alpha: 0.4),
            width: 0.8,
          ),
        ),
      ),
      child: Text(
        'READY',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.accentBlue,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

/// The ticket's shape: a rounded card with two half-circle notches at
/// the tear line ([stub] from the left), a dashed line between them, a
/// wash of the stage's colour over the stub, and a thin rim.
class _TicketPainter extends CustomPainter {
  _TicketPainter({
    required this.colours,
    required this.ready,
    required this.stub,
  });

  final TierColors colours;
  final bool ready;
  final double stub;

  static const double _radius = 20;
  static const double _notch = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // The card minus the two notches: Path.combine(difference) cuts the
    // circles out of the rounded rectangle.
    final card = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(_radius)));
    final notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(stub, 0), radius: _notch))
      ..addOval(
        Rect.fromCircle(center: Offset(stub, size.height), radius: _notch),
      );
    final shape = Path.combine(PathOperation.difference, card, notches);

    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          colors: [
            ready ? colours.glow.withValues(alpha: 0.2) : AppColors.surfaceHigh,
            AppColors.cardTop,
            AppColors.cardBottom,
          ],
          stops: [0, stub / size.width, 1],
        ).createShader(rect),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = ready
            ? colours.mid.withValues(alpha: 0.45)
            : AppColors.cardEdge,
    );
    // The tear line: short dashes between the notches.
    final dash = Paint()
      ..strokeWidth = 1
      ..color = AppColors.textPrimary.withValues(alpha: 0.18);
    for (var y = _notch + 4; y < size.height - _notch - 4; y += 7) {
      canvas.drawLine(Offset(stub, y), Offset(stub, y + 3.5), dash);
    }
  }

  @override
  bool shouldRepaint(_TicketPainter old) =>
      old.colours != colours || old.ready != ready || old.stub != stub;
}
