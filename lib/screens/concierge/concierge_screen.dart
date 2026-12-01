import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/concierge_request.dart';
import '../../providers/concierge_provider.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/section_label.dart';

/// Concierge tab: who answers, quick-request buttons, and your requests
/// with their status. Tapping a request opens its chat.
class ConciergeScreen extends ConsumerWidget {
  const ConciergeScreen({super.key});

  static String chatPath(String requestId) => '/concierge/request/$requestId';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(conciergeProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Concierge')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: [
          const _AgentPanel(),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Quick requests'),
          // A grid inside a list: shrinkWrap = only as tall as its tiles,
          // and no scrolling of its own (the ListView scrolls).
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.6,
            children: [
              for (final type in RequestType.values)
                _QuickRequestTile(
                  type: type,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    final id = ref.read(conciergeProvider.notifier).start(type);
                    context.go(chatPath(id));
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Your requests'),
          if (requests.isEmpty)
            Text(
              'No requests yet. Tap a button above and we take it from there.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          for (final request in requests)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _RequestRow(
                request: request,
                onTap: () => context.go(chatPath(request.id)),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Nadia · EV Club Concierge": the person who answers.
class _AgentPanel extends StatelessWidget {
  const _AgentPanel();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return GlassPanel(
      child: Row(
        children: [
          const AgentAvatar(),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ConciergeNotifier.agentName} · EV Club Concierge',
                  style: textTheme.titleSmall,
                ),
                Text(
                  'Ask for anything. We usually reply within minutes.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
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

class _QuickRequestTile extends StatelessWidget {
  const _QuickRequestTile({required this.type, required this.onTap});

  final RequestType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GlassPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(type.icon, color: colors.primary),
          Text(
            type.label,
            style: Theme.of(context).textTheme.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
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

    return GlassPanel(
      onTap: onTap,
      child: Row(
        children: [
          Icon(request.type.icon, color: colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.type.label, style: textTheme.titleSmall),
                Text(
                  request.lastMessage?.text ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis, // "…" if too long
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  formatDayShort(request.createdAt),
                  style: textTheme.labelSmall?.copyWith(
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
