import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/owner_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/qr_box.dart';

/// The member's QR pass, shown at club events, partner privileges and
/// badge rewards. Replaces the old membership card.
class MemberPassScreen extends ConsumerWidget {
  const MemberPassScreen({super.key, this.title = 'Member pass', this.note});

  final String title;

  /// Line under the QR, e.g. "Show this at Café Mango: 15% off".
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    if (owner == null) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.bottomClearance,
        ),
        children: [
          Text(
            owner.name,
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${owner.memberNumber} · ${owner.car.displayName}',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          // The QR holds the member number. Phase 8: a signed token from
          // the server instead, so it can't be faked.
          Center(child: QrBox(data: 'EVCLUB:${owner.memberNumber}', size: 220)),
          const SizedBox(height: AppSpacing.lg),
          Text(
            note ?? 'Show this at club events and partner venues.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
