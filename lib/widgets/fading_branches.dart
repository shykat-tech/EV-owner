import 'package:material_ui/material_ui.dart';

/// Shows one tab's screen at a time and animates the switch: the new tab
/// fades in and glides up a little while the old one fades out.
///
/// go_router hands us every tab's Navigator ([children]); like
/// IndexedStack, all of them stay alive (scroll position, back history),
/// only the current one is visible.
class FadingBranches extends StatefulWidget {
  const FadingBranches({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<FadingBranches> createState() => _FadingBranchesState();
}

class _FadingBranchesState extends State<FadingBranches>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1, // start fully shown, no animation on app start
  );
  late final Animation<double> _fadeIn = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _glideIn = Tween(
    begin: const Offset(0, 0.02), // 2% of the height below
    end: Offset.zero,
  ).animate(_fadeIn);

  /// The tab that is fading out (null when no switch is running).
  int? _previous;

  @override
  void didUpdateWidget(FadingBranches oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _previous = oldWidget.currentIndex;
      _controller.forward(from: 0).whenComplete(() {
        if (mounted) setState(() => _previous = null);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _branch(i, widget.children[i]),
      ],
    );
  }

  // Every tab gets the SAME wrapper widgets, only with different
  // animations. If the wrappers changed, Flutter would rebuild the tab
  // from scratch and lose its state.
  Widget _branch(int index, Widget child) {
    final isCurrent = index == widget.currentIndex;
    final isPrevious = index == _previous;

    return Offstage(
      // Hidden tabs are taken out of painting and hit-testing entirely.
      offstage: !isCurrent && !isPrevious,
      child: TickerMode(
        // Pause animations in tabs you can't see.
        enabled: isCurrent,
        child: IgnorePointer(
          ignoring: !isCurrent,
          child: FadeTransition(
            opacity: isCurrent
                ? _fadeIn
                : isPrevious
                ? ReverseAnimation(_fadeIn) // 1 → 0
                : kAlwaysCompleteAnimation,
            child: SlideTransition(
              position: isCurrent
                  ? _glideIn
                  : const AlwaysStoppedAnimation(Offset.zero),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
