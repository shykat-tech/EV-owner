import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/owner_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/member_card.dart';
import '../../widgets/qr_box.dart';

/// Full-screen membership card with a QR code to show at events and
/// partner venues. Used from Home ("Show card") and from privileges.
class MemberCardScreen extends ConsumerWidget {
  const MemberCardScreen({
    super.key,
    this.note,
    this.style = MemberCardStyle.accent,
    this.heroTag,
  });

  /// The Hero tag of the card this screen was opened from (null: none).
  final String? heroTag;

  /// Accent (from Home) or metallic (from Profile).
  final MemberCardStyle style;

  /// Optional line under the QR, e.g. "Show this at Café Mango: 15% off".
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    if (owner == null) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Membership card')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.bottomClearance,
        ),
        children: [
          // Hero: the card "flies" here from Home / Profile.
          _MaybeHero(
            tag: heroTag,
            child: MemberCard(
              style: style,
              memberName: owner.name,
              memberNumber: owner.memberNumber,
              carName: owner.car.displayName,
              memberSince: owner.joinedAt.year.toString(),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          // The QR holds the member number. Phase 8: a signed token
          // from the server instead, so it can't be faked.
          Center(child: QrBox(data: 'EVCLUB:${owner.memberNumber}')),
          const SizedBox(height: AppSpacing.md),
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

/// A Hero only when there's a tag (the privilege card has none).
class _MaybeHero extends StatelessWidget {
  const _MaybeHero({required this.tag, required this.child});

  final String? tag;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = tag;
    return t == null ? child : Hero(tag: t, child: child);
  }
}
