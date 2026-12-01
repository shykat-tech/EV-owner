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
import '../../widgets/glass_panel.dart';
import '../concierge/concierge_screen.dart';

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
                      color: colors.error,
                      backgroundColor: colors.outline,
                    ),
                  ),
                ),
                Text(
                  '$secondsLeft',
                  style: textTheme.displayLarge?.copyWith(color: colors.error),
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

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Icon(Icons.sos, size: 64, color: colors.error),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Help is on the way',
          textAlign: TextAlign.center,
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Our team has been alerted. Stay with your car if it is safe.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.lg),
        GlassPanel(
          borderColor: colors.error,
          child: Row(
            children: [
              Icon(Icons.my_location, color: colors.error),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Location shared', style: textTheme.titleSmall),
                    Text(
                      locationText,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        // Red, not the accent: emergencies are always red.
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: () => _call(context, EmergencyNumbers.nationalEmergency),
          icon: const Icon(Icons.call),
          label: const Text('Call 999'),
        ),
        const SizedBox(height: AppSpacing.sm),
        _HelpAction(
          icon: Icons.local_shipping_outlined,
          title: 'Request flatbed tow',
          subtitle: 'Our concierge sends the nearest truck',
          onTap: () => _requestTow(context, ref),
        ),
        const SizedBox(height: AppSpacing.sm),
        _HelpAction(
          icon: Icons.support_agent,
          title: 'Call concierge',
          subtitle: 'Talk to the EV Club team',
          onTap: () => _call(context, EmergencyNumbers.concierge),
        ),
        const SizedBox(height: AppSpacing.xl),
        OutlinedButton(
          onPressed: () => _imSafe(context),
          child: const Text('I am safe'),
        ),
      ],
    );
  }
}

class _HelpAction extends StatelessWidget {
  const _HelpAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return GlassPanel(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: colors.onSurface),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}
