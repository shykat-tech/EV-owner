import 'package:add_2_calendar/add_2_calendar.dart' as calendar;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/club_data.dart';
import '../../models/club_event.dart';
import '../../providers/owner_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/qr_box.dart';
import '../../theme/app_icons.dart';

/// Club → Event → Ticket: QR to scan at the door, and Add to calendar.
class EventTicketScreen extends ConsumerWidget {
  const EventTicketScreen({super.key, required this.eventId});

  final String eventId;

  /// Opens the phone's calendar app with the event filled in.
  Future<void> _addToCalendar(BuildContext context, ClubEvent event) async {
    // `calendar.` prefix: add_2_calendar's Event, not ours.
    final added = await calendar.Add2Calendar.addEvent2Cal(
      calendar.Event(
        title: event.title,
        description: event.description,
        location: event.place,
        startDate: event.startsAt,
        endDate: event.endsAt,
      ),
    );
    if (!added && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't open the calendar")),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ClubData.eventById(eventId);
    final owner = ref.watch(ownerProvider);
    if (event == null || owner == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Your ticket')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.bottomClearance,
        ),
        children: [
          GlassPanel(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Text(
                  event.title,
                  style: textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${formatDayShort(event.startsAt)} · '
                  '${formatTime(event.startsAt)}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  event.place,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                // Ticket QR: which event + which member.
                QrBox(data: 'EVCLUB-TICKET:${event.id}:${owner.memberNumber}'),
                const SizedBox(height: AppSpacing.lg),
                Text(owner.name, style: textTheme.titleMedium),
                Text(
                  owner.memberNumber,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: () => _addToCalendar(context, event),
            icon: const Icon(AppIcons.calendarAdd),
            label: const Text('Add to calendar'),
          ),
        ],
      ),
    );
  }
}
