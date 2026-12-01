import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/club_data.dart';
import '../../models/club_event.dart';
import '../../providers/owner_provider.dart';
import '../../providers/rsvp_provider.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';

/// Club tab (Cinematic direction + the Configurator date strip):
/// a strip of the next 14 days, one event as a big "poster", the other
/// events as a slim list, then partner privileges.
///
/// Stateful: which event is on the poster is local UI state
/// (like `useState(selectedId)`).
class ClubScreen extends ConsumerStatefulWidget {
  const ClubScreen({super.key});

  @override
  ConsumerState<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends ConsumerState<ClubScreen> {
  /// The event on the poster. null = the next one.
  String? _selectedId;

  static String _eventPath(ClubEvent event) => '/home/club/event/${event.id}';

  @override
  Widget build(BuildContext context) {
    final events = ClubData.upcomingEvents();
    final rsvps = ref.watch(rsvpProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    final hero = events.firstWhere(
      (e) => e.id == _selectedId,
      orElse: () => events.first,
    );
    final others = events.where((e) => e.id != hero.id).toList();

    return Scaffold(
      // Opened from Home now: a top bar with the back chevron.
      appBar: AppBar(),
      body: ListView(
        padding: EdgeInsets.only(
          top: AppSpacing.xs,
          bottom: AppSpacing.bottomClearance,
        ),
        children: staggered([
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text('Club', style: textTheme.displaySmall),
          ),
          const SizedBox(height: AppSpacing.md),
          _DateStrip(
            events: events,
            selected: hero.startsAt,
            onEventDay: (event) => setState(() => _selectedId = event.id),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: _EventPoster(
              event: hero,
              going: rsvps.contains(hero.id),
              onOpen: () => context.go(_eventPath(hero)),
              onGoing: () {
                HapticFeedback.lightImpact();
                ref.read(rsvpProvider.notifier).toggle(hero.id);
              },
              onTicket: () => context.go('${_eventPath(hero)}/ticket'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final event in others)
            _SlimRow(
              leading:
                  '${event.startsAt.day} '
                  '${formatMonthShort(event.startsAt)}',
              title: event.title,
              trailing: rsvps.contains(event.id) ? 'Going' : null,
              onTap: () => context.go(_eventPath(event)),
            ),
          const SizedBox(height: AppSpacing.xl),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              'PARTNER PRIVILEGES',
              style: textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
                letterSpacing: 2,
              ),
            ),
          ),
          for (final privilege in ClubData.privileges)
            _SlimRow(
              title: privilege.partnerName,
              subtitle: privilege.offer,
              onTap: () => context.go('/home/club/privilege/${privilege.id}'),
            ),
        ]),
      ),
    );
  }
}

/// The next 14 days in a row. Days with an event get a dot and can be
/// tapped to put that event on the poster.
class _DateStrip extends StatelessWidget {
  const _DateStrip({
    required this.events,
    required this.selected,
    required this.onEventDay,
  });

  final List<ClubEvent> events;
  final DateTime selected;
  final void Function(ClubEvent event) onEventDay;

  static const _days = 14;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final today = dateOnly(DateTime.now());

    return SizedBox(
      height: 64,
      // A horizontal list, built lazily (like a scrollable flex row).
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        itemCount: _days,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, index) {
          final day = DateTime(today.year, today.month, today.day + index);
          final event = events
              .where((e) => dateOnly(e.startsAt) == day)
              .firstOrNull;
          final isSelected = day == dateOnly(selected);
          final foreground = isSelected
              ? colors.onPrimary
              : event != null
              ? colors.onSurface
              : colors.onSurfaceVariant;

          return Material(
            // A key per day, so tests can tap a specific date.
            key: ValueKey('day-${day.month}-${day.day}'),
            color: isSelected ? colors.primary : Colors.transparent,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: BorderSide(
                color: isSelected ? colors.primary : colors.outline,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: event == null ? null : () => onEventDay(event),
              child: SizedBox(
                width: 44,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      formatWeekdayShort(day).substring(0, 2).toUpperCase(),
                      style: textTheme.labelSmall?.copyWith(color: foreground),
                    ),
                    Text(
                      '${day.day}',
                      style: textTheme.titleMedium?.copyWith(color: foreground),
                    ),
                    // A dot under days that have an event.
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: event == null
                            ? Colors.transparent
                            : isSelected
                            ? colors.onPrimary
                            : colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One event as a film poster: the owner's car in a glow of its colour,
/// date and place, a big serif title, and the RSVP button.
class _EventPoster extends ConsumerWidget {
  const _EventPoster({
    required this.event,
    required this.going,
    required this.onOpen,
    required this.onGoing,
    required this.onTicket,
  });

  final ClubEvent event;
  final bool going;
  final VoidCallback onOpen;
  final VoidCallback onGoing;
  final VoidCallback onTicket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final accent = AppAccent.of(context);
    final carImage = ref.watch(ownerProvider)?.car.imagePath;

    return Material(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      color: colors.surfaceContainer,
      child: InkWell(
        onTap: onOpen,
        child: SizedBox(
          height: 340,
          child: Stack(
            children: [
              // Soft silver glow, bottom-left.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.4, 0.5),
                      radius: 1.1,
                      colors: [
                        accent.base.withValues(alpha: 0.55),
                        colors.surfaceContainer,
                      ],
                    ),
                  ),
                ),
              ),
              // The car, a little cut off on the right like a film still.
              Positioned(
                left: AppSpacing.xl,
                right: -AppSpacing.xxl,
                top: AppSpacing.xl,
                child: carImage == null
                    ? Icon(event.icon, size: 96, color: accent.light)
                    : Image.asset(carImage, fit: BoxFit.contain),
              ),
              // Fade to dark at the bottom, so the text is readable.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        colors.surface.withValues(alpha: 0),
                        colors.surface.withValues(alpha: 0.95),
                      ],
                      stops: const [0.35, 0.9],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: AppSpacing.lg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatDayShort(event.startsAt)} · '
                              '${formatTime(event.startsAt)}'
                          .toUpperCase(),
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(event.title, style: textTheme.headlineMedium),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        if (going)
                          FilledButton.icon(
                            onPressed: onTicket,
                            icon: const Icon(AppIcons.qrCode),
                            label: const Text('Ticket'),
                          )
                        else
                          FilledButton(
                            onPressed: onGoing,
                            child: const Text("I'm going"),
                          ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            going
                                ? "You're going · ${event.goingCount + 1} going"
                                : '${event.goingCount} members going',
                            style: textTheme.bodySmall?.copyWith(
                              color: going
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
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
    );
  }
}

/// A quiet list row with a hairline: optional date on the left,
/// serif title (+ subtitle), optional tag, chevron.
class _SlimRow extends StatelessWidget {
  const _SlimRow({
    required this.title,
    required this.onTap,
    this.leading,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final VoidCallback onTap;
  final String? leading;
  final String? subtitle;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final lead = leading;
    final sub = subtitle;
    final tag = trailing;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.outline)),
          ),
          child: Row(
            children: [
              if (lead != null)
                SizedBox(
                  width: 56,
                  child: Text(
                    lead,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      // Serif, at list size.
                      style: textTheme.headlineSmall?.copyWith(
                        fontSize: textTheme.titleMedium?.fontSize,
                      ),
                    ),
                    if (sub != null)
                      Text(
                        sub,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (tag != null)
                Text(
                  tag,
                  style: textTheme.labelSmall?.copyWith(color: colors.primary),
                ),
              Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
