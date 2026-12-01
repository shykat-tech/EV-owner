import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/concierge_request.dart';
import '../../providers/concierge_provider.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import 'concierge_screen.dart';
import '../../theme/app_icons.dart';

/// Concierge → one request: status steps on top, the chat, and a
/// message box at the bottom that moves up with the keyboard.
///
/// Opens full screen (over the tabs), so the keyboard has room.
class RequestChatScreen extends ConsumerWidget {
  const RequestChatScreen({
    super.key,
    required this.requestId,
    this.autofocus = false,
  });

  /// From the path: `/home/concierge/request/:requestId`
  final String requestId;

  /// Open with the keyboard up (from `?focus=1`, a free-text request).
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch only this request: `.select` rebuilds the screen when *it*
    // changes, not when another request does.
    final request = ref.watch(
      conciergeProvider.select(
        (requests) => requests.where((r) => r.id == requestId).firstOrNull,
      ),
    );
    if (request == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This request no longer exists.')),
      );
    }

    // The list is drawn bottom-up (reverse: true), so item 0 is the
    // newest message. That keeps the chat stuck to the bottom, also
    // when the keyboard opens.
    final newestFirst = request.messages.reversed.toList();
    final typing = request.awaitingReply;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const AgentAvatar(size: AppSpacing.xl),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(request.type.label)),
          ],
        ),
      ),
      // Default true: when the keyboard opens, the body gets shorter
      // instead of being covered.
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: StatusSteps(status: request.status),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              reverse: true,
              // Drag the chat down to hide the keyboard.
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: newestFirst.length + (typing ? 1 : 0),
              itemBuilder: (context, index) {
                if (typing) {
                  if (index == 0) return const _TypingBubble();
                  index -= 1; // the rest are messages
                }
                return _MessageBubble(message: newestFirst[index]);
              },
            ),
          ),
          _Composer(
            autofocus: autofocus,
            onSend: (text) =>
                ref.read(conciergeProvider.notifier).send(request.id, text),
          ),
        ],
      ),
    );
  }
}

/// Sent ── In progress ── Done, filled up to the current step.
class StatusSteps extends StatelessWidget {
  const StatusSteps({super.key, required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        for (final (index, step) in RequestStatus.values.indexed) ...[
          // A line between two steps (not before the first one).
          if (index > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                color: step.index <= status.index
                    ? colors.primary
                    : colors.outline,
              ),
            ),
          _Step(
            label: step.label,
            reached: step.index <= status.index,
            current: step == status,
            textTheme: textTheme,
            colors: colors,
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.label,
    required this.reached,
    required this.current,
    required this.textTheme,
    required this.colors,
  });

  final String label;
  final bool reached;
  final bool current;
  final TextTheme textTheme;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // AnimatedContainer: colour changes fade instead of jumping.
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: AppSpacing.md,
          height: AppSpacing.md,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: reached ? colors.primary : null,
            border: Border.all(
              color: reached ? colors.primary : colors.outline,
              width: 2,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: current ? colors.onSurface : colors.onSurfaceVariant,
            fontWeight: current ? FontWeight.w600 : null,
          ),
        ),
      ],
    );
  }
}

/// One message. Yours: right, in the accent gradient.
/// Ours: left, on a dark surface.
class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = AppAccent.of(context);
    final mine = message.fromMember;

    const round = Radius.circular(AppRadius.lg);
    const sharp = Radius.circular(AppRadius.sm);

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        // At most 3/4 of the screen wide.
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            gradient: mine ? accent.gradient : null,
            color: mine ? null : colors.surfaceContainerHigh,
            // The corner next to the sender is sharper, like a speech tail.
            borderRadius: BorderRadius.only(
              topLeft: round,
              topRight: round,
              bottomLeft: mine ? round : sharp,
              bottomRight: mine ? sharp : round,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                message.text,
                style: textTheme.bodyMedium?.copyWith(
                  color: mine ? accent.onAccent : colors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                formatTime(message.sentAt),
                style: textTheme.labelSmall?.copyWith(
                  color: mine
                      ? accent.onAccent.withValues(alpha: 0.7)
                      : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Ayesha is typing…" while you wait for a reply.
/// Static text on purpose: an endless animation here would also never
/// let `pumpAndSettle` in the tests finish.
class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text(
          '${ConciergeNotifier.agentName} is typing…',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }
}

/// The message box + send button. Stateful because it owns the
/// TextEditingController (which must be disposed).
class _Composer extends StatefulWidget {
  const _Composer({required this.onSend, this.autofocus = false});

  final void Function(String text) onSend;
  final bool autofocus;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    // SafeArea(top: false): stay above the phone's gesture bar,
    // but don't add space at the top.
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                autofocus: widget.autofocus,
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 4, // grows up to 4 lines, then scrolls
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(hintText: 'Message'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Rebuilds only the button when the text changes, so it is
            // enabled only when there's something to send.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, child) => IconButton.filled(
                tooltip: 'Send',
                onPressed: value.text.trim().isEmpty ? null : _send,
                icon: const Icon(AppIcons.arrowUp),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
