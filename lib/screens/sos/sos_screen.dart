import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/emergency_numbers.dart';
import '../../models/concierge_request.dart';
import '../../providers/concierge_provider.dart';
import '../../providers/location_provider.dart';
import '../../theme/app_spacing.dart';
import '../concierge/concierge_screen.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';
import '../../theme/app_colors.dart';

/// SOS, step 2 and 3: a 5-second countdown you can cancel, then the
/// Help screen (location, Call 999, tow, concierge, "I am safe").
///
/// One screen with two states (counting / help) instead of two routes,
/// so Back during the countdown simply cancels.
class SosScreen extends ConsumerStatefulWidget {
  const SosScreen({super.key});

  static const path = '/sos';
  static const countdownSeconds = 5;

  @override
  ConsumerState<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends ConsumerState<SosScreen> {
  int _secondsLeft = SosScreen.countdownSeconds;
  Timer? _timer;

  bool get _helpActive => _secondsLeft == 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel(); // Cancel pressed or screen closed: stop counting
    super.dispose();
  }

  void _tick() {
    setState(() => _secondsLeft--);
    if (_helpActive) {
      _timer?.cancel();
      HapticFeedback.heavyImpact();
      // Phase 8: send the alert + location to our team here.
    } else {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _helpActive
            ? const _HelpView()
            : _CountdownView(
                secondsLeft: _secondsLeft,
                onCancel: () => context.pop(),
              ),
      ),
    );
  }
}

class _CountdownView extends StatelessWidget {
  const _CountdownView({required this.secondsLeft, required this.onCancel});

  final int secondsLeft;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // How far the countdown is, 0.0 → 1.0 (fills the ring).
    final progress = 1 - secondsLeft / SosScreen.countdownSeconds.toDouble();

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const Spacer(),
          Text('Sending SOS in', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: 180,
            height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  // TweenAnimationBuilder: the ring glides to the new
                  // value each second instead of jumping.
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: progress),
                    duration: const Duration(milliseconds: 900),
                    builder: (context, value, _) => CircularProgressIndicator(
                      value: value,
                      strokeWidth: 8,
                      color: AppColors.sos,
                      backgroundColor: colors.outline,
                    ),
                  ),
                ),
                Text(
                  '$secondsLeft',
                  style: textTheme.displayLarge?.copyWith(color: AppColors.sos),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'We will share your location with the EV Club team.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onCancel,
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpView extends ConsumerWidget {
  const _HelpView();

  Future<void> _call(BuildContext context, String number) async {
    // tel: opens the phone's dialler with the number filled in.
    // The person still presses Call (no CALL_PHONE permission needed).
    final opened = await launchUrl(Uri(scheme: 'tel', path: number));
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Couldn't open the dialler. Call $number.")),
      );
    }
  }

  void _requestTow(BuildContext context, WidgetRef ref) {
    final id = ref.read(conciergeProvider.notifier).start(RequestType.tow);
    context.go(ConciergeScreen.chatPath(id));
  }

  void _imSafe(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Glad you're safe. SOS closed.")),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final location = ref.watch(currentLocationProvider);

    // AsyncValue.when: one branch per state (like a switch on
    // isLoading / data / error in React Query).
    final locationText = location.when(
      loading: () => 'Finding your location…',
      error: (_, _) => 'Location unavailable',
      data: (point) => point == null
          ? 'Location unavailable'
          : '${point.latitude.toStringAsFixed(5)}, '
                '${point.longitude.toStringAsFixed(5)}',
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: staggered([
              // Header: red SOS tile + what is happening.
              Row(
                children: [
                  Container(
                    width: AppSpacing.xxl,
                    height: AppSpacing.xxl,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.sos,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Text(
                      'SOS',
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.onSos,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Help is on the way', style: textTheme.titleLarge),
                        Text(
                          'Our team has your location. Stay with your car '
                          'if it is safe.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              // The most important action, biggest and red.
              _HelpAction(
                icon: AppIcons.phone,
                title: 'Call 999',
                subtitle: 'Police · fire · ambulance',
                emergency: true,
                onTap: () => _call(context, EmergencyNumbers.nationalEmergency),
              ),
              const SizedBox(height: AppSpacing.sm),
              _HelpAction(
                icon: AppIcons.tow,
                title: 'Request flatbed tow',
                subtitle: 'Nearest truck, sent by our concierge',
                onTap: () => _requestTow(context, ref),
              ),
              const SizedBox(height: AppSpacing.sm),
              _HelpAction(
                icon: AppIcons.headset,
                title: 'Call concierge',
                subtitle: 'Talk to the EV Club team',
                onTap: () => _call(context, EmergencyNumbers.concierge),
              ),
              const SizedBox(height: AppSpacing.sm),
              _HelpAction(
                icon: AppIcons.myLocation,
                title: 'Location shared',
                subtitle: locationText,
              ),
            ]),
          ),
        ),
        // "I am safe" pinned at the bottom, always reachable.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _imSafe(context),
              icon: const Icon(AppIcons.check),
              label: const Text('I am safe'),
            ),
          ),
        ),
      ],
    );
  }
}

/// One help option as a card. [emergency]: big and red (Call 999).
/// Without [onTap] it's information only (no chevron).
class _HelpAction extends StatelessWidget {
  const _HelpAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.emergency = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool emergency;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final foreground = emergency ? AppColors.onSos : colors.onSurface;
    final muted = emergency
        ? AppColors.onSos.withValues(alpha: 0.85)
        : colors.onSurfaceVariant;

    return Material(
      color: emergency ? AppColors.sos : colors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(emergency ? AppSpacing.lg : AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: foreground, size: emergency ? 32 : 24),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style:
                          (emergency
                                  ? textTheme.titleLarge
                                  : textTheme.titleSmall)
                              ?.copyWith(color: foreground),
                    ),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              if (onTap != null) Icon(AppIcons.chevronRight, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
