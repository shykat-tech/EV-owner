import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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
        child: AnimatedBuilder(
          animation: _hold,
          builder: (context, child) {
            return SizedBox(
              width: PillNavBar.height,
              height: PillNavBar.height,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Grows a little while held.
                  Transform.scale(
                    scale: 1 + _hold.value * 0.12,
                    child: Container(
                      width: PillNavBar.height - 4,
                      height: PillNavBar.height - 4,
                      decoration: BoxDecoration(
                        color: colors.error,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: colors.error.withValues(
                              alpha: 0.3 + _hold.value * 0.4,
                            ),
                            blurRadius: 12 + _hold.value * 20,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: child,
                    ),
                  ),
                  // The ring that fills up over 3 seconds.
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: _hold.value,
                      strokeWidth: 4,
                      color: colors.onError,
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                ],
              ),
            );
          },
          // `child` is built once and passed into builder (cheaper).
          child: Text(
            'SOS',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: colors.onError, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
