import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/club_data.dart';
import '../../models/club_event.dart';
import '../../providers/rsvp_provider.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/section_label.dart';

/// Club tab: upcoming events, then partner privileges.
class ClubScreen extends ConsumerWidget {
  const ClubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ClubData.upcomingEvents();
    final rsvps = ref.watch(rsvpProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Club')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: [
          const SectionLabel('Upcoming events'),
          for (final event in events)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: EventCard(
                event: event,
                going: rsvps.contains(event.id),
                // Path with the event's id in it: /club/event/purbachal-drive
                onTap: () => context.go('/club/event/${event.id}'),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Partner privileges'),
          for (final privilege in ClubData.privileges)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _PrivilegeRow(
                privilege: privilege,
                onTap: () => context.go('/club/privilege/${privilege.id}'),
              ),
            ),
        ],
      ),
    );
  }
}

/// An event: date block (day + month) on the left, title / time / place.
/// Public: Home's "Coming up" can reuse it.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.going,
    this.onTap,
  });

  final ClubEvent event;
  final bool going;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final accent = AppAccent.of(context);

    return GlassPanel(
      onTap: onTap,
      borderColor: going ? accent.base : null,
      child: Row(
        children: [
          // Date block in the accent gradient.
          Container(
            width: AppSpacing.xxl + AppSpacing.sm,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              gradient: accent.gradient,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              children: [
                Text(
                  '${event.startsAt.day}',
                  style: textTheme.headlineSmall?.copyWith(
                    color: accent.onAccent,
                  ),
                ),
                Text(
                  formatMonthShort(event.startsAt).toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(color: accent.onAccent),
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
                  '${formatTime(event.startsAt)}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  going
                      ? "You're going · ${event.goingCount + 1} going"
                      : '${event.goingCount} going',
                  style: textTheme.bodySmall?.copyWith(
                    color: going ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _PrivilegeRow extends StatelessWidget {
  const _PrivilegeRow({required this.privilege, required this.onTap});

  final Privilege privilege;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return GlassPanel(
      onTap: onTap,
      child: Row(
        children: [
          Icon(privilege.icon, color: colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(privilege.partnerName, style: textTheme.titleSmall),
                Text(
                  privilege.offer,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}
