import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/appearance.dart';
import '../../providers/appearance_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_spacing.dart';
import '../../utils/haptics.dart';
import '../../widgets/motion.dart';
import '../../widgets/section_label.dart';

/// Profile → Appearance: the accent colour, the background tone, motion
/// and haptics. Changes apply instantly (the whole app re-themes) and are
/// saved.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  static const path = '/profile/appearance';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    void set(Appearance next) {
      Haptics.selectionClick();
      notifier.update(next);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xxl,
        ),
        children: staggered([
          const _Preview(),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Accent'),
          Text(
            'For progress, gauges, streak days and highlights.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final accent in AccentChoice.values)
                _Swatch(
                  accent: accent,
                  selected: appearance.accent == accent,
                  onTap: () => set(appearance.copyWith(accent: accent)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Background'),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final tone in ToneChoice.values) ...[
                if (tone != ToneChoice.values.first)
                  const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ToneTile(
                    tone: tone,
                    selected: appearance.tone == tone,
                    onTap: () => set(appearance.copyWith(tone: tone)),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Motion & touch'),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: AppShapes.frostedCard(),
            child: Column(
              children: [
                _SwitchRow(
                  label: 'Reduce motion',
                  detail: 'Stops the glows, light sweeps and floating badges',
                  value: appearance.reduceMotion,
                  onChanged: (on) => set(appearance.copyWith(reduceMotion: on)),
                ),
                const Divider(),
                _SwitchRow(
                  label: 'Haptics',
                  detail: 'Small vibrations on taps, swipes and milestones',
                  value: appearance.haptics,
                  onChanged: (on) => set(appearance.copyWith(haptics: on)),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: TextButton(
              onPressed: () => set(const Appearance()),
              child: const Text('Back to default'),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A small sample of the app in the chosen look: a ring, a number, a
/// progress bar and a chip, all in the accent.
class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppShapes.frostedCard(AppRadius.xl),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 64,
            child: CircularProgressIndicator(
              value: 0.7,
              strokeWidth: 5,
              strokeCap: StrokeCap.round,
              color: AppColors.live,
              backgroundColor: AppColors.surfaceHighest,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PREVIEW',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textTertiary,
                    letterSpacing: 1.4,
                  ),
                ),
                Text('860 km driven', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: const LinearProgressIndicator(
                    value: 0.86,
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: ShapeDecoration(
                    color: AppColors.live.withValues(alpha: 0.14),
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: AppColors.live.withValues(alpha: 0.4),
                        width: 0.8,
                      ),
                    ),
                  ),
                  child: Text(
                    '140 km to go',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.live,
                      fontWeight: FontWeight.w600,
                    ),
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

/// One accent: a colour circle (a white ring + tick when chosen) and its
/// name.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AccentChoice accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${accent.label} accent',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: AppMotion.quick,
              width: 48,
              height: 48,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.pill : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.color,
                ),
                child: selected
                    ? const Icon(
                        AppIcons.check,
                        size: 18,
                        color: AppColors.onPill,
                      )
                    : null,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              accent.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One background tone: its gradient as a little tile, and its name.
class _ToneTile extends StatelessWidget {
  const _ToneTile({
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  final ToneChoice tone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.quick,
        height: 96,
        alignment: Alignment.bottomLeft,
        padding: const EdgeInsets.all(AppSpacing.sm + 2),
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tone.top, tone.mid, tone.base],
          ),
          shape: AppShapes.continuous(
            AppRadius.lg,
            side: BorderSide(
              color: selected ? AppColors.live : AppColors.cardEdge,
              width: selected ? 1.6 : 0.8,
            ),
          ),
        ),
        child: Text(tone.label, style: Theme.of(context).textTheme.labelMedium),
      ),
    );
  }
}

/// A label with a line of detail, and a switch on the right.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // The whole row toggles, not only the small switch (like iOS).
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: textTheme.bodyLarge),
                  Text(
                    detail,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
