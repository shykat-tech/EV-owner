import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/owner.dart';
import '../../providers/owner_provider.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/car_hero.dart';
import '../../widgets/glass_icon_button.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/member_card.dart';

/// Home tab: the owner's car on a studio backdrop, then a sheet with
/// car stats, membership and what's coming up.
///
/// A ConsumerWidget: reads the signed-up owner from [ownerProvider].
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const double _heroHeight = 340;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    // The router only shows Home after onboarding, so owner is set.
    // (Just in case, show nothing for the moment it's null.)
    if (owner == null) return const SizedBox.shrink();

    // Light status-bar icons (clock, battery), since the top is dark.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.bottomClearance),
          children: [
            // Stack: the sheet starts a bit *above* the bottom of the hero,
            // so it overlaps the car backdrop (like the reference).
            Stack(
              children: [
                CarHero(
                  height: _heroHeight,
                  imagePath: owner.car.imagePath,
                  overlay: _TopBar(firstName: owner.firstName),
                  // The sheet below covers this much of the hero's bottom.
                  bottomOverlap: AppSpacing.xl,
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    top: _heroHeight - AppSpacing.xl,
                  ),
                  child: _InfoSheet(owner: owner),
                ),
              ],
            ),
          ],
        ),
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
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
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
                Text(firstName, style: textTheme.headlineLarge),
              ],
            ),
          ),
          GlassIconButton(
            icon: Icons.notifications_none,
            tooltip: 'Notifications',
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

/// The rounded sheet that slides over the car backdrop.
class _InfoSheet extends StatelessWidget {
  const _InfoSheet({required this.owner});

  final Owner owner;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final accent = AppAccent.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // Top: lighter, with a hint (15%) of the accent; fades into the
        // plain background further down.
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(colors.surfaceContainerHigh, accent.dark, 0.15)!,
            colors.surface,
          ],
        ),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CarTitle(owner: owner),
          const SizedBox(height: AppSpacing.md),
          const _StatsPanel(),
          const SizedBox(height: AppSpacing.md),
          _MembershipPanel(owner: owner),
          const SizedBox(height: AppSpacing.lg),
          Text('Coming up', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          const _UpcomingRow(
            icon: Icons.description_outlined,
            label: 'Insurance renewal',
            value: 'Due in 12 days · 13 Dec',
          ),
          const SizedBox(height: AppSpacing.sm),
          const _UpcomingRow(
            icon: Icons.event_outlined,
            label: 'Club drive to Purbachal',
            value: 'Sat, 14 Dec · 24 going',
          ),
        ],
      ),
    );
  }
}

/// Car name + type on the left, colour chip on the right.
class _CarTitle extends StatelessWidget {
  const _CarTitle({required this.owner});

  final Owner owner;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(owner.car.displayName, style: textTheme.titleLarge),
              Text(
                owner.car.bodyType,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        GlassPanel(
          radius: AppRadius.pill,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // A small dot in the car's real colour.
              Container(
                width: AppSpacing.md,
                height: AppSpacing.md,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: owner.car.colour,
                  border: Border.all(color: colors.outline),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(owner.car.colourName, style: textTheme.labelMedium),
            ],
          ),
        ),
      ],
    );
  }
}

/// Four quick stats in one glass panel.
/// Fake numbers until the charging log and trips exist (Phases 4 and 7).
class _StatsPanel extends StatelessWidget {
  const _StatsPanel();

  @override
  Widget build(BuildContext context) {
    return const GlassPanel(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          _Stat(
            icon: Icons.route_outlined,
            value: '12,480 km',
            label: 'Driven',
          ),
          _Stat(
            icon: Icons.bolt_outlined,
            value: '186 kWh',
            label: 'This month',
          ),
          _Stat(
            icon: Icons.payments_outlined,
            value: '৳2,350',
            label: 'Charging',
          ),
          _Stat(icon: Icons.map_outlined, value: '9', label: 'Trips'),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    // Expanded: the 4 stats share the width equally (like flex: 1 each).
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: colors.onSurfaceVariant),
          const SizedBox(height: AppSpacing.sm),
          Text(value, style: textTheme.titleSmall, maxLines: 1),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// Membership number + "Show card" on the left, mini card on the right.
class _MembershipPanel extends StatelessWidget {
  const _MembershipPanel({required this.owner});

  final Owner owner;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return GlassPanel(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Membership',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  owner.memberNumber,
                  style: textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: () {}, // full-screen card + QR comes later
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('Show card'),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // A small copy of the real card: draw it at full size (320 wide),
          // then FittedBox scales it down to fit 120.
          SizedBox(
            width: 120,
            child: FittedBox(
              child: SizedBox(
                width: 320,
                child: MemberCard(
                  memberName: owner.name,
                  memberNumber: owner.memberNumber,
                  carName: owner.car.displayName,
                  memberSince: owner.joinedAt.year.toString(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A pill-shaped row: icon, label + value, round white arrow button.
class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return GlassPanel(
      radius: AppRadius.pill,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      onTap: () {}, // real screens get linked in later phases
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(value, style: textTheme.titleSmall),
              ],
            ),
          ),
          // Round white button, like the reference's edit button.
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xs),
            decoration: BoxDecoration(
              color: colors.onSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.arrow_forward, color: colors.surface, size: 20),
          ),
        ],
      ),
    );
  }
}
