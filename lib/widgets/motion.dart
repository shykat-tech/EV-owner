import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Makes anything tappable the Apple way: no ripple; while your finger is
/// down it sinks slightly (scale 0.97), and on release it springs back.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.pressedScale = 0.97,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1,
        // Sink fast, settle back slowly with a tiny overshoot.
        duration: _down ? const Duration(milliseconds: 90) : AppMotion.standard,
        curve: _down ? Curves.easeOut : AppMotion.spring,
        child: AnimatedOpacity(
          opacity: _down ? 0.85 : 1,
          duration: AppMotion.quick,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Fades a widget in while it rises a few pixels, after a short delay
/// based on [index]. Give a list's children increasing indexes and they
/// arrive one after another (a "stagger"), like iOS screens.
///
/// Respects the phone's "Remove animations": then it shows at once.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  /// Delay between two neighbours; capped so long lists don't drag.
  static const _step = Duration(milliseconds: 55);
  static const _maxSteps = 8;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final steps = widget.index.clamp(0, Reveal._maxSteps);
    final delay = Reveal._step * steps;
    final total = delay + AppMotion.slow;
    _controller = AnimationController(vsync: this, duration: total);
    // Interval: wait for the delay part, then animate.
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delay.inMilliseconds / total.inMilliseconds,
        1,
        curve: AppMotion.ease,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.value == 0 && !_controller.isAnimating) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _progress.value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - _progress.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Wraps each widget in a [Reveal] with increasing indexes:
/// `children: staggered([...])`.
List<Widget> staggered(List<Widget> children) => [
  for (final (index, child) in children.indexed)
    Reveal(index: index, child: child),
];

/// A slow, endless 0 → 1 loop for subtle ambient motion: a breathing
/// glow ([reverse] true: 0 → 1 → 0, eased) or a light sweep ([reverse]
/// false: 0 → 1, then again from 0).
///
/// With the phone's "Remove animations" on it doesn't run at all and
/// holds [still]. (Tests switch that on, so pumpAndSettle can finish.)
class AmbientLoop extends StatefulWidget {
  const AmbientLoop({
    super.key,
    required this.duration,
    required this.builder,
    this.reverse = true,
    this.still = 0.5,
    this.child,
  });

  final Duration duration;
  final bool reverse;
  final double still;

  /// Builds the frame for the current value [t] (0 → 1). [child] is
  /// passed through untouched (built once, cheaper).
  final Widget Function(BuildContext context, double t, Widget? child) builder;
  final Widget? child;

  @override
  State<AmbientLoop> createState() => _AmbientLoopState();
}

class _AmbientLoopState extends State<AmbientLoop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = widget.still;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: widget.reverse);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = widget.reverse
            ? Curves.easeInOut.transform(_controller.value)
            : _controller.value;
        return widget.builder(context, t, child);
      },
    );
  }
}
