import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/club_data.dart';
import '../../models/owner.dart';
import '../../models/vehicle_document.dart';
import '../../providers/charging_provider.dart';
import '../../providers/documents_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/rsvp_provider.dart';
import '../../providers/trips_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/car_image.dart';
import '../../widgets/glass_icon_button.dart';
import '../../widgets/member_card.dart';
import '../../widgets/motion.dart';
import '../garage/documents_screen.dart';

/// Home tab: a bento grid of frosted tiles over a soft, blurred glow of
/// the owner's car. Greeting, the car, stats, the next document (with a
/// countdown bar), membership, and the next club event.
///
/// Only our own data: no access to the car's systems (no battery, range
/// or temperature), see CLAUDE.md.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    // The router only shows Home after onboarding, so owner is set.
    if (owner == null) return const SizedBox.shrink();

    final trips = ref.watch(tripTotalsProvider);
    final thisMonth = ref.watch(thisMonthChargingProvider);
    // Documents are sorted soonest-expiry first, so the first is "next".
    final documents = ref.watch(documentsProvider);
    final nextDocument = documents.isEmpty ? null : documents.first;

    // Light status-bar icons (clock, battery), since the page is dark.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(child: _AmbientGlow(owner: owner)),
            ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                MediaQuery.paddingOf(context).top + AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.bottomClearance,
              ),
              children: staggered([
                _TopBar(firstName: owner.firstName),
                _CarShowcase(owner: owner),
                _TilePair(
                  left: _StatTile(
                    icon: AppIcons.speed,
                    label: 'Driven',
                    value: formatNumber(
                      trips.km,
                      decimals: trips.km < 100 ? 1 : 0,
                    ),
                    unit: 'km',
                    onTap: () => context.go('/garage/trips'),
                  ),
                  right: _StatTile(
                    icon: AppIcons.charging,
                    label: 'This month',
                    value: formatNumber(thisMonth.kWh),
                    unit: 'kWh',
                    onTap: () => context.go('/garage/charging'),
                  ),
                ),
                _DocumentTile(document: nextDocument),
                _TilePair(
                  left: _StatTile(
                    icon: AppIcons.money,
                    label: 'Charging spend',
                    value: formatTaka(thisMonth.costBdt),
                    onTap: () => context.go('/garage/charging'),
                  ),
                  right: _StatTile(
                    icon: AppIcons.route,
                    label: 'Trips',
                    value: '${trips.trips}',
                    onTap: () => context.go('/garage/trips'),
                  ),
                ),
                _MembershipCard(owner: owner),
                const _SectionTitle('Coming up'),
                const _EventTile(),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// The page background: the owner's car, hugely enlarged and blurred
/// into a soft glow of its colours, then darkened. The tiles on top are
/// translucent, so they look frosted, without a costly live blur.
class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({required this.owner});

  final Owner owner;

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: the blurred picture is drawn once and reused,
    // even while the list scrolls over it.
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.background),
          Align(
            alignment: const Alignment(0, -0.75),
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Transform.scale(
                scale: 2.2,
                child: SizedBox(
                  width: 260,
                  child: CarImage(
                    imagePath: owner.car.imagePath,
                    colour: owner.car.colour,
                    colourName: owner.car.colourName,
                  ),
                ),
              ),
            ),
          ),
          // Fade to black further down, so the lower tiles stay calm.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.background.withValues(alpha: 0.35),
                  AppColors.background.withValues(alpha: 0.85),
                  AppColors.background,
                ],
                stops: const [0, 0.5, 0.85],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Greeting on the left, notifications button on the right.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.firstName});

  final String firstName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back,',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(firstName, style: textTheme.displaySmall),
              ],
            ),
          ),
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

/// The car in the owner's colour, with its name and colour chip.
class _CarShowcase extends StatelessWidget {
  const _CarShowcase({required this.owner});

  final Owner owner;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final car = owner.car;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 0.88,
                child: CarImage(
                  imagePath: car.imagePath,
                  colour: car.colour,
                  colourName: car.colourName,
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(car.displayName, style: textTheme.titleLarge),
                    Text(
                      car.bodyType,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              // Colour chip: a dot in the car's colour + its name.
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md - AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
                decoration: const ShapeDecoration(
                  color: AppColors.surfaceHigh,
                  shape: StadiumBorder(
                    side: BorderSide(color: AppColors.glassBorder, width: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: car.colour,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.hairline),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(car.colourName, style: textTheme.labelMedium),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The tile surface used by every Home tile: translucent graphite over
/// the glow, a hairline edge, continuous corners. Sinks when pressed.
class _Tile extends StatelessWidget {
  const _Tile({required this.child, this.onTap, this.height});

  final Widget child;
  final VoidCallback? onTap;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.all(AppSpacing.md + 2),
          decoration: ShapeDecoration(
            color: AppColors.surfaceHigh.withValues(alpha: 0.72),
            shape: AppShapes.continuous(
              AppRadius.lg - 2,
              side: const BorderSide(color: AppColors.glassBorder, width: 0.5),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Two tiles side by side.
class _TilePair extends StatelessWidget {
  const _TilePair({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(child: right),
      ],
    );
  }
}

/// A big number with a small unit after it, as ONE text ("1.1 km"), so
/// screen readers (and tests) read it naturally.
class _BigValue extends StatelessWidget {
  const _BigValue({required this.value, this.unit, this.size});

  final String value;
  final String? unit;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final u = unit;

    // Text.rich: one text, differently styled parts (like nested <span>s).
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          text: value,
          // Big and light, like the reference.
          style: textTheme.headlineLarge?.copyWith(
            fontSize: size,
            fontWeight: FontWeight.w400,
            letterSpacing: -1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          children: [
            if (u != null)
              TextSpan(
                text: ' $u',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
        maxLines: 1,
      ),
    );
  }
}

/// Small square-ish tile: icon top-left, then label and big value.
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    this.unit,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? unit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return _Tile(
      height: 150,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: colors.onSurface),
          const Spacer(),
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          _BigValue(value: value, unit: unit),
        ],
      ),
    );
  }
}

/// The wide tile: the next document's countdown, with a bar that fills
/// as the expiry comes closer (30 days → due). Amber when due soon, red
/// when expired; no documents yet → a prompt to add one.
class _DocumentTile extends StatelessWidget {
  const _DocumentTile({required this.document});

  final VehicleDocument? document;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final doc = document;

    if (doc == null) {
      return _Tile(
        onTap: () => context.go(DocumentsScreen.addPath),
        child: Row(
          children: [
            Icon(AppIcons.document, size: 24, color: colors.onSurface),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Expiry reminders', style: textTheme.titleSmall),
                  Text(
                    'Add your tax token, insurance and more',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(AppIcons.add, color: colors.primary),
          ],
        ),
      );
    }

    final today = DateTime.now();
    final days = doc.daysLeft(today);
    final status = doc.status(today);
    // Bar: empty 30+ days before expiry, full on the day.
    final window = VehicleDocument.dueSoonDays;
    final progress = (1 - days / window).clamp(0.0, 1.0);
    final barColour =
        DocumentRow.statusColor(context, status) ?? colors.primary;

    return _Tile(
      onTap: () => context.go('/garage/documents'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(doc.type.icon, size: 24, color: colors.onSurface),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.type.label,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(doc.describe(today), style: textTheme.titleSmall),
                  ],
                ),
              ),
              _BigValue(
                value: days < 0 ? '0' : '$days',
                unit: days == 1 ? 'day' : 'days',
                size: 44,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _ProgressBar(value: progress, colour: barColour),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Text(
                '$window days',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
              const Spacer(),
              Text(
                'Expiry',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A thin rounded bar; the filled part glows softly in its colour.
/// Grows from 0 when it first appears.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value, required this.colour});

  final double value; // 0 → 1
  final Color colour;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 4,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              // Track.
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceHighest,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              // Fill, animating its width in from 0.
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value),
                duration: AppMotion.slow * 2,
                curve: AppMotion.ease,
                builder: (context, t, _) => Container(
                  width: constraints.maxWidth * t,
                  decoration: BoxDecoration(
                    color: colour,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    boxShadow: [
                      BoxShadow(
                        color: colour.withValues(alpha: 0.5),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Membership: the card itself is the block. Tap anywhere on it and it
/// flies (Hero) into the full-screen card with your QR code.
class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.owner});

  final Owner owner;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: 'Show membership card',
      child: Pressable(
        onTap: () => context.go('/home/card'),
        pressedScale: 0.98,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Membership',
                        style: textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(AppIcons.qrCode, size: 16, color: colors.primary),
                    const SizedBox(width: AppSpacing.xs + 2),
                    // Flexible: on big system font sizes it shortens with "…"
                    // instead of overflowing.
                    Flexible(
                      child: Text(
                        'Tap to show QR',
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.primary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Hero(
                tag: MemberCard.homeHeroTag,
                child: MemberCard(
                  memberName: owner.name,
                  memberNumber: owner.memberNumber,
                  carName: owner.car.displayName,
                  memberSince: owner.joinedAt.year.toString(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.md,
        0,
        AppSpacing.sm,
      ),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

/// The next club event: date block, title, who's going, chevron.
class _EventTile extends ConsumerWidget {
  const _EventTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final event = ClubData.upcomingEvents().first;
    final going = ref.watch(rsvpProvider).contains(event.id);

    return _Tile(
      onTap: () => context.go('/club/event/${event.id}'),
      child: Row(
        children: [
          // Date block: day number over the month.
          SizedBox(
            width: AppSpacing.xxl,
            child: Column(
              children: [
                Text(
                  '${event.startsAt.day}',
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                    color: colors.primary,
                  ),
                ),
                Text(
                  formatMonthShort(event.startsAt).toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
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
                  '${formatTime(event.startsAt)} · '
                  '${going ? "You're going" : '${event.goingCount} going'}',
                  style: textTheme.bodySmall?.copyWith(
                    color: going ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(AppIcons.chevronRight, size: 18, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}
