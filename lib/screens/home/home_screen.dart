import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/owner.dart';
import '../../models/vehicle_document.dart';
import '../../providers/charging_provider.dart';
import '../../providers/documents_provider.dart';
import '../../providers/trips_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/rsvp_provider.dart';
import '../../data/club_data.dart';
import '../../utils/date_format.dart';
import '../garage/documents_screen.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_spacing.dart';
import '../../utils/number_format.dart';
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

    // Documents are sorted soonest-expiry first, so the first is "next".
    final documents = ref.watch(documentsProvider);
    final nextDocument = documents.isEmpty ? null : documents.first;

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
                  colour: owner.car.colour,
                  colourName: owner.car.colourName,
                  overlay: _TopBar(firstName: owner.firstName),
                  // The sheet below covers this much of the hero's bottom.
                  bottomOverlap: AppSpacing.xl,
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    top: _heroHeight - AppSpacing.xl,
                  ),
                  child: _InfoSheet(owner: owner, nextDocument: nextDocument),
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
  const _InfoSheet({required this.owner, required this.nextDocument});

  final Owner owner;
  final VehicleDocument? nextDocument; // null = no documents added yet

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
          _NextDocumentRow(document: nextDocument),
          const SizedBox(height: AppSpacing.sm),
          const _NextEventRow(),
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

/// Four quick stats in one glass panel. Tap → charging log.
class _StatsPanel extends ConsumerWidget {
  const _StatsPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Real: this month's charging totals, from the charging log.
    final thisMonth = ref.watch(thisMonthChargingProvider);
    // Real: all recorded trips.
    final trips = ref.watch(tripTotalsProvider);

    return GlassPanel(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      onTap: () => context.go('/garage/charging'),
      child: Row(
        children: [
          _Stat(
            icon: Icons.route_outlined,
            value: formatKm(trips.km),
            label: 'Driven',
          ),
          _Stat(
            icon: Icons.bolt_outlined,
            value: '${formatNumber(thisMonth.kWh)} kWh',
            label: 'This month',
          ),
          _Stat(
            icon: Icons.payments_outlined,
            value: formatTaka(thisMonth.costBdt),
            label: 'Charging',
          ),
          _Stat(
            icon: Icons.map_outlined,
            value: '${trips.trips}',
            label: 'Trips',
          ),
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
                  onPressed: () => context.go('/home/card'),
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
    this.onTap,
    this.highlight,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final Color? highlight; // e.g. amber when a document is due soon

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
      onTap: onTap,
      borderColor: highlight,
      child: Row(
        children: [
          Icon(icon, color: highlight ?? colors.primary),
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

/// "Coming up" row for the next expiring document, or a prompt to add one.
class _NextDocumentRow extends StatelessWidget {
  const _NextDocumentRow({required this.document});

  final VehicleDocument? document;

  @override
  Widget build(BuildContext context) {
    final document = this.document;
    if (document == null) {
      return _UpcomingRow(
        icon: Icons.description_outlined,
        label: 'Documents',
        value: 'Add documents for expiry reminders',
        onTap: () => context.go(DocumentsScreen.addPath),
      );
    }

    final today = DateTime.now();
    return _UpcomingRow(
      icon: document.type.icon,
      label: document.type.label,
      value: document.describe(today),
      highlight: DocumentRow.statusColor(context, document.status(today)),
      onTap: () => context.go('/garage/documents'),
    );
  }
}

/// "Coming up" row for the next club event (marks it if you're going).
class _NextEventRow extends ConsumerWidget {
  const _NextEventRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ClubData.upcomingEvents().first;
    final going = ref.watch(rsvpProvider).contains(event.id);

    return _UpcomingRow(
      icon: Icons.event_outlined,
      label: going ? "${event.title} · you're going" : event.title,
      value:
          '${formatDayShort(event.startsAt)} · ${event.goingCount + (going ? 1 : 0)} going',
      onTap: () => context.go('/club/event/${event.id}'),
    );
  }
}
