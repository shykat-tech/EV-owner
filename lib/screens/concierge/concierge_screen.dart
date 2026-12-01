import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/concierge_request.dart';
import '../../providers/concierge_provider.dart';
import '../../providers/owner_provider.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';

/// Concierge tab, chat-first: "How can we help?", quick-request chips,
/// recent requests with their status, and a message box.
class ConciergeScreen extends ConsumerWidget {
  const ConciergeScreen({super.key});

  static String chatPath(String requestId) =>
      '/home/concierge/request/$requestId';

  void _start(BuildContext context, WidgetRef ref, RequestType type) {
    HapticFeedback.selectionClick();
    final id = ref.read(conciergeProvider.notifier).start(type);
    // A free-text request opens with the keyboard ready (?focus=1).
    context.go(
      type == RequestType.other ? '${chatPath(id)}?focus=1' : chatPath(id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(conciergeProvider);
    final firstName = ref.watch(ownerProvider)?.firstName ?? 'there';
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    // Chat-first (Cinematic direction): a big question, suggestions,
    // recent requests, and a message box at the bottom.
    return Scaffold(
      // Opened from Home now: a top bar with the back chevron.
      appBar: AppBar(),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              children: staggered([
                const Align(
                  alignment: Alignment.centerLeft,
                  child: AgentAvatar(),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'How can we help, $firstName?',
                  style: textTheme.displaySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${ConciergeNotifier.agentName} and the team are online · '
                  'replies in minutes',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                // Wrap: chips flow onto the next line when the row is full
                // (like flex-wrap: wrap).
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final type in RequestType.values)
                      if (type != RequestType.other)
                        ActionChip(
                          avatar: Icon(type.icon, size: 18),
                          label: Text(type.label),
                          onPressed: () => _start(context, ref, type),
                        ),
                  ],
                ),
                if (requests.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'RECENT',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      letterSpacing: 2,
                    ),
                  ),
                  for (final request in requests)
                    _RequestRow(
                      request: request,
                      onTap: () => context.go(chatPath(request.id)),
                    ),
                ],
              ]),
            ),
          ),
          // The "message box": opens a new free-text request.
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.navBar, // sits just above the tab bar
            ),
            child: _MessageBoxButton(
              hint: 'Message ${ConciergeNotifier.agentName}…',
              onTap: () => _start(context, ref, RequestType.other),
            ),
          ),
        ],
      ),
    );
  }
}

/// Looks like a text field; tapping it starts a chat with the keyboard up.
class _MessageBoxButton extends StatelessWidget {
  const _MessageBoxButton({required this.hint, required this.onTap});

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainer,
      shape: StadiumBorder(side: BorderSide(color: colors.outline)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  hint,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
              IconButton.filled(
                tooltip: 'New message',
                onPressed: onTap,
                icon: const Icon(AppIcons.arrowUp),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Round avatar with the concierge's initial, in the accent gradient.
/// Public: the chat screen uses it too.
class AgentAvatar extends StatelessWidget {
  const AgentAvatar({super.key, this.size = AppSpacing.xxl});

  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: accent.gradient,
        shape: BoxShape.circle,
      ),
      child: Text(
        ConciergeNotifier.agentName[0], // first letter: 'N'
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: accent.onAccent),
      ),
    );
  }
}

class _RequestRow extends StatelessWidget {
  const _RequestRow({required this.request, required this.onTap});

  final ConciergeRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.outline)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(request.type.label, style: textTheme.titleSmall),
                  Text(
                    '${formatDayShort(request.createdAt)} · '
                    '${request.lastMessage?.text ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis, // "…" if too long
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            StatusChip(status: request.status),
          ],
        ),
      ),
    );
  }
}

/// A small pill: "Sent" / "In progress" / "Done".
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Done = filled accent; the others = outlined.
    final done = status == RequestStatus.done;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: done ? colors.primary : null,
        border: Border.all(color: colors.primary),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: done ? colors.onPrimary : colors.primary),
      ),
    );
  }
}
