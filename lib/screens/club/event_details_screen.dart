import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/club_data.dart';
import '../../providers/rsvp_provider.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../widgets/glass_panel.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';

/// Club → Event: big header, when/where, description, RSVP.
/// Once you're going: "View ticket".
class EventDetailsScreen extends ConsumerWidget {
  const EventDetailsScreen({super.key, required this.eventId});

  /// From the path: `/home/club/event/:eventId`
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ClubData.eventById(eventId);
    if (event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This event no longer exists.')),
      );
    }

    final going = ref.watch(rsvpProvider).contains(event.id);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final accent = AppAccent.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          // Header: accent gradient with the event's icon (photo later).
          Container(
            height: 160,
            decoration: BoxDecoration(
              gradient: accent.gradient,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(event.icon, size: 72, color: accent.onAccent),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(event.title, style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.md),
          GlassPanel(
            child: Column(
              children: [
                _InfoLine(
                  icon: AppIcons.calendar,
                  text:
                      '${formatDayShort(event.startsAt)} · '
                      '${formatTime(event.startsAt)} – '
                      '${formatTime(event.endsAt)}',
                ),
                const SizedBox(height: AppSpacing.sm),
                _InfoLine(icon: AppIcons.place, text: event.place),
                const SizedBox(height: AppSpacing.sm),
                _InfoLine(
                  icon: AppIcons.people,
                  text: going
                      ? "You and ${event.goingCount} others are going"
                      : '${event.goingCount} members going',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Actions first, so they're visible without scrolling.
          if (going) ...[
            FilledButton.icon(
              onPressed: () =>
                  context.go('/home/club/event/${event.id}/ticket'),
              icon: const Icon(AppIcons.qrCode),
              label: const Text('View ticket'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => ref.read(rsvpProvider.notifier).toggle(event.id),
              child: const Text("Can't make it"),
            ),
          ] else
            FilledButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                ref.read(rsvpProvider.notifier).toggle(event.id);
              },
              child: const Text("I'm going"),
            ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            event.description,
            style: textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ]),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: AppSpacing.lg - AppSpacing.xs, color: colors.primary),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
