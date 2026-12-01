import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../providers/asset_manifest_provider.dart';
import '../theme/app_accent.dart';
import '../theme/app_colors.dart';

/// The onboarding's moving background. It stays on screen through
/// Welcome → Name → Phone → Code, so it never restarts.
///
/// - Plays `assets/video/onboarding_loop.mp4` (muted, looping) if the file
///   exists, with `onboarding_poster.webp` underneath while it loads.
/// - Without the video: a drawn night-drive scene (road, passing lights).
///
/// [stage] (0–3) is the "camera": each step zooms in a little more and
/// gets darker and softer, so the form stands out.
class CinematicBackdrop extends StatelessWidget {
  const CinematicBackdrop({super.key, required this.stage});

  final int stage;

  static const videoPath = 'assets/video/onboarding_loop.mp4';
  static const posterPath = 'assets/video/onboarding_poster.webp';

  @override
  Widget build(BuildContext context) {
    // TweenAnimationBuilder: when `stage` changes, `t` glides from the old
    // value to the new one (e.g. 1.0 → 2.0) and we rebuild every frame.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: stage.toDouble()),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeInOutCubic,
      // `child` is built once and passed in (the video must not restart).
      child: const _Scene(),
      builder: (context, t, scene) {
        final zoom = 1 + 0.07 * t; // 1.00 → 1.21
        final blur = math.max(0.0, t - 1) * 3; // sharp, then up to 6
        final dim = 0.2 + 0.12 * t; // darker each step
        return Stack(
          fit: StackFit.expand,
          children: [
            // Always the same wrappers (blur 0 still uses ImageFiltered),
            // so the scene below keeps its state.
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: Transform.scale(scale: zoom, child: scene),
            ),
            ColoredBox(color: AppColors.background.withValues(alpha: dim)),
            // Darker at the bottom, where the text and cards are.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background.withValues(alpha: 0),
                    AppColors.background.withValues(alpha: 0.85),
                  ],
                  stops: const [0.45, 1],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Picks video or drawn scene, depending on which files exist.
class _Scene extends ConsumerWidget {
  const _Scene();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assets = ref.watch(assetManifestProvider).value ?? const {};
    final hasPoster = assets.contains(CinematicBackdrop.posterPath);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasPoster)
          Image.asset(CinematicBackdrop.posterPath, fit: BoxFit.cover)
        else
          const _NightDrive(),
        if (assets.contains(CinematicBackdrop.videoPath))
          const _LoopingVideo(path: CinematicBackdrop.videoPath),
      ],
    );
  }
}

/// A muted, looping video that fills the screen (like CSS
/// `object-fit: cover`). Pauses while the app is in the background.
class _LoopingVideo extends StatefulWidget {
  const _LoopingVideo({required this.path});

  final String path;

  @override
  State<_LoopingVideo> createState() => _LoopingVideoState();
}

// WidgetsBindingObserver: get told when the app goes to the background.
class _LoopingVideoState extends State<_LoopingVideo>
    with WidgetsBindingObserver {
  late final VideoPlayerController _controller = VideoPlayerController.asset(
    widget.path,
  );
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Future<void> _start() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      await _controller.setVolume(0);
      await _controller.play();
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      // Some cheap phones can't decode it: the poster / drawn scene stays.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_ready) return;
    if (state == AppLifecycleState.resumed) {
      _controller.play();
    } else {
      _controller.pause(); // save battery while not visible
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = _controller.value.size;
    // Fade the video in over the poster once its first frame is ready.
    return AnimatedOpacity(
      opacity: _ready ? 1 : 0,
      duration: const Duration(milliseconds: 600),
      child: _ready
          ? FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: VideoPlayer(_controller),
              ),
            )
          : const SizedBox.expand(),
    );
  }
}

/// The stand-in until the real video exists: a dark road at night seen
/// from the driver's seat, a glow on the horizon in the accent colour,
/// lane marks rushing towards you and city lights passing by.
/// Brand-neutral on purpose: no car is shown.
class _NightDrive extends StatefulWidget {
  const _NightDrive();

  @override
  State<_NightDrive> createState() => _NightDriveState();
}

class _NightDriveState extends State<_NightDrive>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drive = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the phone's "Remove animations" setting (tests use it too):
    // then the scene is a still picture.
    if (MediaQuery.disableAnimationsOf(context)) {
      _drive.stop();
    } else if (!_drive.isAnimating) {
      _drive.repeat();
    }
  }

  @override
  void dispose() {
    _drive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context);
    return CustomPaint(
      painter: _NightDrivePainter(progress: _drive, glow: accent.base),
      child: const SizedBox.expand(),
    );
  }
}

class _NightDrivePainter extends CustomPainter {
  // `repaint: progress`: repaint on every animation tick, without
  // rebuilding any widgets (cheaper than setState).
  _NightDrivePainter({required this.progress, required this.glow})
    : super(repaint: progress);

  final Animation<double> progress;
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final horizon = Offset(w / 2, h * 0.52);
    final t = progress.value;

    // Sky: near-black, a little lighter towards the horizon.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.background,
            Color.lerp(AppColors.background, AppColors.studioLight, 0.35)!,
            AppColors.background,
          ],
          stops: const [0, 0.52, 1],
        ).createShader(Offset.zero & size),
    );

    // Glow on the horizon in the accent colour (a city far away).
    canvas.drawCircle(
      horizon,
      w * 0.9,
      Paint()
        ..shader = RadialGradient(
          colors: [glow.withValues(alpha: 0.35), glow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: horizon, radius: w * 0.9)),
    );

    // The road: two edges running from the bottom corners to the horizon.
    final edge = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.25)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(-w * 0.2, h), horizon, edge);
    canvas.drawLine(Offset(w * 1.2, h), horizon, edge);

    // Lane marks: they start small at the horizon and grow as they come
    // closer. `depth` 0 = horizon, 1 = at your feet; squared for perspective.
    final lane = Paint()..color = AppColors.pill.withValues(alpha: 0.5);
    for (var i = 0; i < 6; i++) {
      final depth = (i / 6 + t) % 1;
      final p = depth * depth;
      final y = horizon.dy + (h - horizon.dy) * p;
      final length = 4 + 60 * p;
      final width = 1 + 5 * p;
      canvas.drawRect(
        Rect.fromCenter(center: Offset(w / 2, y), width: width, height: length),
        lane,
      );
    }

    // Lights passing on both sides (street lamps, other cars): soft dots
    // that drift outwards and grow, then start again.
    for (var i = 0; i < 10; i++) {
      final side = i.isEven ? -1 : 1;
      final depth = (i / 10 + t * 0.7) % 1;
      final p = depth * depth;
      final x = horizon.dx + side * (w * 0.08 + w * 0.7 * p);
      final y = horizon.dy - h * 0.04 - h * 0.25 * p + (i % 3) * 6;
      final radius = 1.5 + 14 * p;
      final colour = i % 3 == 0 ? glow : AppColors.warning;
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()
          ..color = colour.withValues(alpha: 0.6 * (1 - p * 0.6))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(_NightDrivePainter oldDelegate) =>
      oldDelegate.glow != glow;
}
