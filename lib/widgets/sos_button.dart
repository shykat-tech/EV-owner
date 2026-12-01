import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'pill_nav_bar.dart';

/// The red SOS button. You must **hold it for 3 seconds** (a ring fills
/// up around it) so it can't go off by accident in a pocket.
/// A short tap only shows a hint.
class SosButton extends StatefulWidget {
  const SosButton({super.key, required this.onTriggered});

  /// Called once the button has been held long enough.
  final VoidCallback onTriggered;

  static const holdDuration = Duration(seconds: 3);

  @override
  State<SosButton> createState() => _SosButtonState();
}

// SingleTickerProviderStateMixin: gives the AnimationController its
// "ticker" (a callback every frame). Same as in the card reveal.
class _SosButtonState extends State<SosButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: SosButton.holdDuration,
  )..addStatusListener(_onHoldStatus);

  /// true from the moment SOS fires until the finger lifts.
  bool _triggered = false;

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _triggered = true;
      HapticFeedback.heavyImpact();
      _hold.reset();
      widget.onTriggered();
    }
  }

  void _onPressStart() {
    _triggered = false;
    HapticFeedback.lightImpact();
    _hold.forward(from: 0); // the ring starts filling
  }

  void _onPressEnd({required bool lifted}) {
    if (_triggered) return;
    final wasShortTap = _hold.value < 0.3;
    _hold.reverse(); // ring empties again
    if (lifted && wasShortTap) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Hold the SOS button for 3 seconds to call for help'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: 'SOS. Hold for 3 seconds to call for help.',
      // GestureDetector: raw touch events. Down = start filling,
      // up / cancel (finger slid away) = stop.
      child: GestureDetector(
        onTapDown: (_) => _onPressStart(),
        onTapUp: (_) => _onPressEnd(lifted: true),
        onTapCancel: () => _onPressEnd(lifted: false),
        // At rest it matches the tab bar: the same graphite circle with
        // a hairline edge and a small red "SOS". Red only takes over while
        // you hold it: the ring fills, then the circle floods red.
        child: AnimatedBuilder(
          animation: _hold,
          builder: (context, _) {
            final t = _hold.value; // 0 → 1 over the 3-second hold
            final textTheme = Theme.of(context).textTheme;
            return SizedBox(
              width: PillNavBar.height,
              height: PillNavBar.height,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Solid (no blur): crisp and identical on every phone.
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      // Graphite → red as the hold progresses.
                      color: Color.lerp(
                        AppColors.navBar,
                        colors.error,
                        Curves.easeIn.transform(t),
                      ),
                      border: Border.all(
                        color: Color.lerp(
                          AppColors.glassBorder,
                          colors.error,
                          t,
                        )!,
                        width: 0.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                  ),
                  // The ring that fills up over 3 seconds (hidden at rest).
                  if (t > 0)
                    Padding(
                      padding: const EdgeInsets.all(3),
                      child: SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: t,
                          strokeWidth: 2.5,
                          strokeCap: StrokeCap.round,
                          color: Color.lerp(colors.error, colors.onError, t),
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                    ),
                  Text(
                    'SOS',
                    style: textTheme.labelMedium?.copyWith(
                      color: Color.lerp(colors.error, colors.onError, t),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
