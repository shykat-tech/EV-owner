import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/club_event.dart';
import '../../providers/rsvp_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../widgets/motion.dart';

/// "Coming up" on Home: one row of event cards you swipe through. Each
/// card is ~80% of the screen wide, so the next one peeks in.
class ComingUpRow extends StatelessWidget {
  const ComingUpRow({super.key, required this.events});

  final List<ClubEvent> events;

  static const double height = 200; // room for large system text

  @override
  Widget build(BuildContext context) {
    final cardWidth = MediaQuery.sizeOf(context).width * 0.8;
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        itemCount: events.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm + 2),
        itemBuilder: (context, index) => SizedBox(
          width: cardWidth,
          child: _EventCard(event: events[index]),
        ),
      ),
    );
  }
}

/// One event, like a small poster: a date tile, "You're going" if you
/// RSVP'd, the title, when and where, who's going, and the event's icon
/// large and faint in the corner.
class _EventCard extends ConsumerWidget {
  const _EventCard({required this.event});

  final ClubEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final going = ref.watch(rsvpProvider).contains(event.id);
    // Others going, plus you if you are.
    final count = event.goingCount + (going ? 1 : 0);

    return Pressable(
      onTap: () => context.go('/home/club/event/${event.id}'),
      pressedScale: 0.98,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: AppShapes.frostedCard(),
        child: Stack(
          children: [
            // The poster's picture: the event's icon, huge and faint.
            Positioned(
              right: -22,
              bottom: -30,
              child: Icon(
                event.icon,
                size: 150,
                color: AppColors.textPrimary.withValues(alpha: 0.05),
              ),
            ),
            // A soft light in the top-right corner.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(1, -1),
                      radius: 1,
                      colors: [
                        AppColors.accentBlue.withValues(alpha: 0.10),
                        AppColors.accentBlue.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DateTile(date: event.startsAt),
                      const Spacer(),
                      if (going) const _GoingChip(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  Text(
                    event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      const Icon(
                        AppIcons.place,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          '${formatTime(event.startsAt)} · ${event.place}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      const _MemberStack(),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '$count going',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.textPrimary,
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
    );
  }
}

/// The day large, the month small, on a glass tile.
class _DateTile extends StatelessWidget {
  const _DateTile({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: 48,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
      decoration: ShapeDecoration(
        color: AppColors.surfaceHighest,
        shape: AppShapes.continuous(
          AppRadius.md - 4,
          side: const BorderSide(color: AppColors.cardEdge, width: 0.8),
        ),
      ),
      child: Column(
        children: [
          Text(
            '${date.day}',
            style: textTheme.headlineSmall?.copyWith(height: 1.1),
          ),
          Text(
            formatMonthShort(date).toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// "✓ Going": the light-blue capsule shown when you've RSVP'd.
class _GoingChip extends StatelessWidget {
  const _GoingChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.check, size: 12, color: AppColors.accentBlue),
          const SizedBox(width: AppSpacing.xs),
          Text(
            'You’re going',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.accentBlue,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Three overlapping member circles (initials), like a face pile.
/// Members' photos come with the backend (Phase 8).
class _MemberStack extends StatelessWidget {
  const _MemberStack();

  static const _initials = ['R', 'N', 'T'];
  static const double _size = 22;
  static const double _overlap = 8;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    return SizedBox(
      width: _size + (_initials.length - 1) * (_size - _overlap),
      height: _size,
      child: Stack(
        children: [
          for (var i = 0; i < _initials.length; i++)
            Positioned(
              left: i * (_size - _overlap),
              child: Container(
                width: _size,
                height: _size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.cardEdge, width: 1),
                ),
                child: Text(_initials[i], style: style),
              ),
            ),
        ],
      ),
    );
  }
}
