import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/club_data.dart';
import '../../models/club_badge.dart';
import '../../models/club_event.dart';
import '../../models/owner.dart';
import '../../models/vehicle_document.dart';
import '../../providers/badges_provider.dart';
import '../../providers/charging_provider.dart';
import '../../providers/concierge_provider.dart';
import '../../providers/documents_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/rsvp_provider.dart';
import '../../providers/streak_provider.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/car_image.dart';
import '../../widgets/glass_icon_button.dart';
import '../../widgets/badge_medal.dart';
import '../../widgets/motion.dart';
import '../garage/documents_screen.dart';

/// Home tab (Shykat's gauge reference, option A): avatar and bell, a
/// two-tone welcome, a sideways row of frosted gauge cards floating over
/// the top of the car, which runs off the right edge, then upcoming
/// club events, the concierge, and the next badge (Rewards).
///
/// Monochrome, no card borders. Only our own data: no access to the
/// car's systems (no battery, range or temperature), see CLAUDE.md.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    // The router only shows Home after onboarding, so owner is set.
    if (owner == null) return const SizedBox.shrink();

    final events = ClubData.upcomingEvents();

    // Light status-bar icons (clock, battery), since the page is dark.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            // Studio light from the top-right corner of the screen: fixed
            // (doesn't scroll), fading softly across the page and the car,
            // and showing, blurred, through the glass cards.
            const Positioned.fill(
              child: IgnorePointer(child: _TopRightLight()),
            ),
            ListView(
              padding: EdgeInsets.only(
                top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
                bottom: AppSpacing.bottomClearance,
              ),
              children: staggered([
                _Header(owner: owner),
                _Welcome(owner: owner),
                // The gauge cards float over the top of the car (glass).
                _GaugesOverCar(owner: owner),
                // "If any event comes, show it on the homepage."
                if (events.isNotEmpty) ...[
                  _SectionHeader(
                    title: 'Coming up',
                    action: 'See all',
                    onAction: () => context.go('/home/club'),
                  ),
                  for (final event in events.take(2)) _EventCard(event: event),
                ],
                const _SectionHeader(title: 'Concierge'),
                const _ConciergeCard(),
                _SectionHeader(
                  title: 'Rewards',
                  action: 'See all',
                  onAction: () => context.go('/rewards'),
                ),
                const _RewardsCard(),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar (opens Profile) with the greeting and name beside it on the
/// left, notifications on the right.
///
/// Stateful only for the greeting: a [Timer] switches "Good morning" to
/// "Good afternoon" at 12:00 (and so on) if the app stays open.
class _Header extends StatefulWidget {
  const _Header({required this.owner});

  final Owner owner;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  Timer? _timer;
  String _greeting = greetingFor(DateTime.now());

  @override
  void initState() {
    super.initState();
    _scheduleNextGreeting();
  }

  /// One timer that fires exactly when the greeting changes (no polling),
  /// then plans the next one.
  void _scheduleNextGreeting() {
    final now = DateTime.now();
    _timer = Timer(nextGreetingChange(now).difference(now), () {
      setState(() => _greeting = greetingFor(DateTime.now()));
      _scheduleNextGreeting();
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // like a useEffect cleanup
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.owner;
    final accent = AppAccent.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          // Avatar + greeting are one tap target: the whole group opens
          // Profile (push: Back returns here).
          Expanded(
            child: Tooltip(
              message: 'Profile',
              child: Pressable(
                onTap: () => context.push('/profile'),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: accent.gradient, // silver
                      ),
                      child: Text(
                        owner.firstName.isEmpty ? '' : owner.firstName[0],
                        style: textTheme.titleMedium?.copyWith(
                          color: accent.onAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _greeting,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            owner.firstName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          const _StreakPill(),
          const SizedBox(width: AppSpacing.sm),
          GlassIconButton(
            icon: AppIcons.bell,
            tooltip: 'Notifications',
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

/// The daily streak as a small capsule: a flame and the number. Dimmed
/// until today is logged, bright once it is. Opens the Streak screen.
class _StreakPill extends ConsumerWidget {
  const _StreakPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider);
    final colour = streak.todayDone
        ? AppColors.textPrimary
        : AppColors.textSecondary;

    return Tooltip(
      message: 'Streak',
      child: Semantics(
        button: true,
        label:
            '${streak.current}-day streak'
            '${streak.todayDone ? '' : ', today not logged yet'}',
        excludeSemantics: true,
        child: Pressable(
          onTap: () => context.go('/rewards/streak'),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: ShapeDecoration(
              color: AppColors.surfaceHigh,
              shape: const StadiumBorder(), // capsule
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.streakFill, size: 16, color: colour),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '${streak.current}',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: colour),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Two-tone welcome: a grey line, then a white line, large and light.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.owner});

  final Owner owner;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w400,
      letterSpacing: -0.9,
      height: 1.18,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The name is in the header now; this line is about the car.
          Text(
            'Your ${owner.car.displayName},',
            style: style?.copyWith(color: AppColors.textSecondary),
          ),
          Text('at a glance.', style: style),
        ],
      ),
    );
  }
}

// --- Gauges -----------------------------------------------------------------

/// The sideways row of gauge cards (swipe it).
class _GaugeRow extends ConsumerWidget {
  const _GaugeRow({required this.owner});

  final Owner owner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsProvider);
    final sessions = ref.watch(chargingProvider);
    final thisMonth = ref.watch(thisMonthChargingProvider);
    final km = ref.watch(drivenKmProvider); // odometer + recent trips
    final nextBadge = ref.watch(nextBadgeProvider);
    final today = DateTime.now();

    // 1. Next document: the tick arc fills over the last 30 days.
    final VehicleDocument? next = documents.isEmpty ? null : documents.first;
    final days = next?.daysLeft(today);
    const window = VehicleDocument.dueSoonDays;
    final docProgress = days == null
        ? 0.0
        : (1 - days / window).clamp(0.0, 1.0).toDouble();

    // 2. Charging price this month, on a 0–25 ৳/kWh dial.
    final price = thisMonth.averageCostPerKwh;

    // 4. Driven: the dial shows progress to the next distance badge.
    final toMilestone = nextBadge?.badge.kind == BadgeKind.distance
        ? nextBadge!.progress
        : (km % 1000) / 1000;

    final cards = [
      _GaugeCard(
        label: next?.type.label ?? 'Documents',
        graphic: _TickArc(progress: docProgress),
        value: days == null ? 'Add' : '${math.max(days, 0)}',
        unit: days == null
            ? 'reminders'
            : (days == 1 ? 'day left' : 'days left'),
        onTap: () => context.go(
          next == null ? DocumentsScreen.addPath : '/garage/documents',
        ),
      ),
      _GaugeCard(
        label: 'Charging price',
        graphic: _Dial(progress: price == null ? 0 : price / 25),
        value: price == null ? '–' : '৳${formatNumber(price, decimals: 1)}',
        unit: 'per kWh',
        onTap: () => context.go('/garage/charging'),
      ),
      _GaugeCard(
        label: 'This month',
        graphic: _MiniBars(
          values: [for (final s in sessions.take(7).toList().reversed) s.kWh],
        ),
        value: formatNumber(thisMonth.kWh),
        unit: 'kWh',
        onTap: () => context.go('/garage/charging'),
      ),
      _GaugeCard(
        label: 'Driven',
        graphic: _Dial(progress: toMilestone),
        value: formatNumber(km, decimals: km < 100 ? 1 : 0),
        unit: 'km',
        onTap: () => context.go('/garage/trips'),
      ),
    ];

    return SizedBox(
      height: 172,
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

/// One gauge card: label, a graphic, then a big value with its unit.
/// Frosted glass, no border: it blurs whatever is behind it (the car's
/// roof and hood rise up behind the row).
class _GaugeCard extends StatelessWidget {
  const _GaugeCard({
    required this.label,
    required this.graphic,
    required this.value,
    required this.unit,
    this.onTap,
  });

  final String label;
  final Widget graphic;
  final String value;
  final String unit;
  final VoidCallback? onTap;

  static const double _radius = AppRadius.lg - 4;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Light glass: a little white over a little graphite, brighter on top.
    final top = Color.alphaBlend(
      AppColors.pill.withValues(alpha: 0.10),
      AppColors.surfaceHigh.withValues(alpha: 0.45),
    );
    final bottom = Color.alphaBlend(
      AppColors.pill.withValues(alpha: 0.04),
      AppColors.surfaceHigh.withValues(alpha: 0.45),
    );

    return Pressable(
      onTap: onTap,
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(_radius),
        // .grouped: shares the page's BackdropGroup capture (cheap).
        // TileMode.mirror: no odd colours at the screen's edges.
        child: BackdropFilter.grouped(
          filter: ImageFilter.blur(
            sigmaX: 18,
            sigmaY: 18,
            tileMode: TileMode.mirror,
          ),
          child: Container(
            width: 136,
            padding: const EdgeInsets.all(AppSpacing.md - 2),
            decoration: ShapeDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [top, bottom],
              ),
              shape: AppShapes.continuous(_radius),
            ),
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
                Expanded(child: Center(child: graphic)),
                _Value(value: value, unit: unit),
              ],
            ),
          ),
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

/// The reference's battery gauge: 25 ticks on an arc; the first
/// [progress] share bright, the rest dim, a dot at the current tick.
class _TickArc extends StatelessWidget {
  const _TickArc({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    // Grows in from 0 when the card appears.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: AppMotion.slow * 2,
      curve: AppMotion.ease,
      builder: (context, t, _) =>
          CustomPaint(size: const Size(104, 48), painter: _TickArcPainter(t)),
    );
  }
}

class _TickArcPainter extends CustomPainter {
  _TickArcPainter(this.progress);

  final double progress;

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
      canvas.drawLine(
        centre + dir * inner,
        centre + dir * outer,
        Paint()
          ..color = i <= lit && progress > 0
              ? AppColors.accentBlue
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
  bool shouldRepaint(_TickArcPainter old) => old.progress != progress;
}

/// The reference's range gauge: a round 270° dial with a bright arc.
class _Dial extends StatelessWidget {
  const _Dial({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
      duration: AppMotion.slow * 2,
      curve: AppMotion.ease,
      builder: (context, t, _) =>
          CustomPaint(size: const Size(64, 64), painter: _DialPainter(t)),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final arc = (Offset.zero & size).deflate(5);
    const start = 135 * math.pi / 180; // bottom-left
    const sweep = 270 * math.pi / 180;
    Paint stroke(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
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
        stroke(AppColors.accentBlue),
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.progress != progress;
}

/// Small bars: the last charges' kWh, oldest → newest (newest bright).
class _MiniBars extends StatelessWidget {
  const _MiniBars({required this.values});

  final List<double> values;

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
                      ? AppColors.accentBlue
                      : AppColors.textPrimary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// --- Gauges over the car ---------------------------------------------------

/// The car's stage, with the gauge row on top of it: the car rises up
/// behind the cards, so the frosted cards blur its roof and hood, while
/// the rest of the car below stays sharp.
class _GaugesOverCar extends StatelessWidget {
  const _GaugesOverCar({required this.owner});

  final Owner owner;

  static const double _gauges = 172; // height of the gauge row
  static const double _stage = 260; // height of the car's stage
  static const double _overlap = 48; // only the roof tip slides under

  @override
  Widget build(BuildContext context) {
    // BackdropGroup: all the glass cards share ONE capture of what's
    // behind them, instead of one capture each.
    return BackdropGroup(
      child: SizedBox(
        height: _gauges + _stage - _overlap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: _gauges - _overlap,
              height: _stage,
              child: _CarStage(owner: owner),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: _gauges,
              child: _GaugeRow(owner: owner),
            ),
          ],
        ),
      ),
    );
  }
}

/// A soft white light falling in from the top-right corner.
class _TopRightLight extends StatelessWidget {
  const _TopRightLight();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(1.2, -1.05), // just outside the corner
          radius: 1.7, // × the screen width: reaches down to the car
          colors: [
            AppColors.textPrimary.withValues(alpha: 0.20),
            AppColors.textPrimary.withValues(alpha: 0.07),
            AppColors.textPrimary.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ),
      ),
    );
  }
}

// --- The car ----------------------------------------------------------------

/// The car, large, running off the right edge (like the reference),
/// with a soft floor shadow and its name and colour.
class _CarStage extends StatelessWidget {
  const _CarStage({required this.owner});

  final Owner owner;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final car = owner.car;
    final width = MediaQuery.sizeOf(context).width;

    return SizedBox(
      height: 250,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Floor shadow.
          Positioned(
            left: width * 0.12,
            right: -width * 0.2,
            bottom: 22,
            height: 22,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(
                  Radius.elliptical(400, 22),
                ),
                gradient: RadialGradient(
                  colors: [
                    AppColors.shadow,
                    AppColors.shadow.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          // The car, 1.35× the screen width, starting at 14%: its rear
          // runs off the right edge.
          Positioned(
            left: width * 0.14,
            bottom: 28,
            width: width * 1.35,
            child: IgnorePointer(
              child: CarImage(
                imagePath: car.imagePath,
                colour: car.colour,
                colourName: car.colourName,
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.md,
            bottom: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(car.displayName, style: textTheme.titleMedium),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: car.colour,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.hairline),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Text(
                      car.colourName,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- Lower sections ---------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: textTheme.titleMedium)),
          if (label != null)
            TextButton(onPressed: onAction, child: Text(label)),
        ],
      ),
    );
  }
}

/// A borderless card surface used by the lower sections.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: ShapeDecoration(
            color: AppColors.surfaceHigh,
            shape: AppShapes.continuous(AppRadius.lg - 4),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// An upcoming club event: date, title, time and who's going.
class _EventCard extends ConsumerWidget {
  const _EventCard({required this.event});

  final ClubEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final going = ref.watch(rsvpProvider).contains(event.id);

    return _Card(
      onTap: () => context.go('/home/club/event/${event.id}'),
      child: Row(
        children: [
          SizedBox(
            width: AppSpacing.xxl,
            child: Column(
              children: [
                Text(
                  '${event.startsAt.day}',
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
                ),
                Text(
                  formatMonthShort(event.startsAt).toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, style: textTheme.titleSmall),
                Text(
                  '${formatDayShort(event.startsAt)} · '
                  '${formatTime(event.startsAt)} · '
                  '${going ? "You're going" : '${event.goingCount} going'}',
                  style: textTheme.bodySmall?.copyWith(
                    color: going
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            AppIcons.chevronRight,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

/// "Need anything?": opens the concierge (no longer a tab).
class _ConciergeCard extends StatelessWidget {
  const _ConciergeCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _Card(
      onTap: () => context.go('/home/concierge'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceHighest,
              shape: BoxShape.circle,
            ),
            child: const Icon(AppIcons.concierge, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Need anything?', style: textTheme.titleSmall),
                Text(
                  'Ask ${ConciergeNotifier.agentName}: charging, service, '
                  'tow, paperwork',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            AppIcons.chevronRight,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

/// Rewards: the badge to chase next, with its progress, and how many
/// are earned. Opens the Rewards screen.
class _RewardsCard extends ConsumerWidget {
  const _RewardsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final next = ref.watch(nextBadgeProvider);
    final earned = ref.watch(earnedBadgesProvider);
    // Show the next badge; if everything is earned, the latest one.
    final shown = next ?? earned.firstOrNull;
    if (shown == null) return const SizedBox.shrink();

    return _Card(
      onTap: () => context.go('/rewards'),
      child: Row(
        children: [
          BadgeMedal(
            badge: shown.badge,
            unlocked: shown.isUnlocked,
            progress: shown.progress,
            size: 64,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  next == null
                      ? 'Every badge earned'
                      : 'Next: ${shown.badge.title}',
                  style: textTheme.titleSmall,
                ),
                Text(
                  next == null
                      ? shown.badge.title
                      : '${shown.describe()} · ${earned.length} earned',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (next != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: shown.progress,
                      minHeight: 3,
                      color: AppColors.accentBlue,
                      backgroundColor: AppColors.surfaceHighest,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(
            AppIcons.chevronRight,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
