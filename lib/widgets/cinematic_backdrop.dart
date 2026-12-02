import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../providers/asset_manifest_provider.dart';
import '../theme/app_accent.dart';
import '../theme/app_colors.dart';

/// The onboarding's moving background. It stays on screen through
/// Welcome → Phone → Code, so the video never restarts.
///
/// The video tells one story in parts: each step plays the next
/// [segment] (3 s) and then holds on its last frame; the last step plays
/// to the end. Welcome 0–3 s (headlight → wheel), Phone 3–6 s (seats →
/// rear), Code 6–10 s (mirror → front → lights fully on). Going back
/// replays that step's part.
///
/// - Video: `assets/video/onboarding.mp4`, with `onboarding_poster.webp`
///   (its first frame) underneath while it loads.
/// - No video, or the phone's "Remove animations" is on: the poster
///   (or, without one, a drawn night-drive scene) as a still.
class CinematicBackdrop extends StatelessWidget {
  const CinematicBackdrop({super.key, required this.stage});

  /// 0 = Welcome, 1 = Phone, 2 = Code ([lastStage]).
  final int stage;

  static const videoPath = 'assets/video/onboarding.mp4';
  static const posterPath = 'assets/video/onboarding_poster.webp';

  /// How much video each step plays.
  static const segment = Duration(seconds: 3);

  /// The Code step: it plays from its start to the video's end.
  static const lastStage = 2;

  /// The part of a [length]-long video that [stage] plays, as a record:
  /// stage 1 of a 10 s video → (start: 3 s, end: 6 s); the last stage
  /// runs to the video's end (stage 2 → 6 s to 10 s).
  static ({Duration start, Duration end}) partFor(int stage, Duration length) {
    final start = segment * stage;
    final end = stage >= lastStage ? length : segment * (stage + 1);
    return (
      start: start < length ? start : length,
      end: end < length ? end : length,
    );
  }

  @override
  Widget build(BuildContext context) {
    // TweenAnimationBuilder: when `stage` changes, `t` glides from the old
    // value to the new one; a slight push-in and a little darker each
    // step, so the form stays readable.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: stage.toDouble()),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeInOutCubic,
      // `child` is built here and passed through: same widget type and
      // place every time, so the video's State (and playback) survives.
      child: _Scene(stage: stage),
      builder: (context, t, scene) {
        return Stack(
          fit: StackFit.expand,
          children: [
            Transform.scale(scale: 1 + 0.015 * t, child: scene),
            ColoredBox(
              color: AppColors.background.withValues(alpha: 0.1 + 0.06 * t),
            ),
            // Darker at the bottom, where the text and cards are.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background.withValues(alpha: 0),
                    AppColors.background.withValues(alpha: 0.9),
                  ],
                  stops: const [0.4, 1],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Picks video, poster or drawn scene, depending on which files exist
/// and on the phone's "Remove animations" setting.
class _Scene extends ConsumerWidget {
  const _Scene({required this.stage});

  final int stage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assets = ref.watch(assetManifestProvider).value ?? const {};
    final hasPoster = assets.contains(CinematicBackdrop.posterPath);
    final hasVideo = assets.contains(CinematicBackdrop.videoPath);
    // People who turned animations off get a still picture.
    final still = MediaQuery.disableAnimationsOf(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasPoster)
          Image.asset(CinematicBackdrop.posterPath, fit: BoxFit.cover)
        else
          const _NightDrive(),
        if (hasVideo && !still)
          _StoryVideo(path: CinematicBackdrop.videoPath, stage: stage),
      ],
    );
  }
}

/// Plays the video one [CinematicBackdrop.segment] per stage, then holds
/// (like a scroll-driven story). Muted; pauses in the background.
class _StoryVideo extends StatefulWidget {
  const _StoryVideo({required this.path, required this.stage});

  final String path;
  final int stage;

  @override
  State<_StoryVideo> createState() => _StoryVideoState();
}

// WidgetsBindingObserver: get told when the app goes to the background.
class _StoryVideoState extends State<_StoryVideo> with WidgetsBindingObserver {
  late final VideoPlayerController _controller = VideoPlayerController.asset(
    widget.path,
  );
  bool _ready = false;

  /// Pauses the video at the end of the current part. A Timer is more
  /// exact than watching `position` (which updates only ~twice a second).
  Timer? _stopAt;

  /// true while a part is playing (to resume it after the app returns).
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Future<void> _start() async {
    try {
      await _controller.initialize();
      await _controller.setVolume(0);
      if (!mounted) return;
      setState(() => _ready = true);
      await _playPart(widget.stage, fromStart: true);
    } catch (_) {
      // Some cheap phones can't decode it: the poster stays.
    }
  }

  @override
  void didUpdateWidget(_StoryVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_ready || oldWidget.stage == widget.stage) return;
    // Forward: keep playing from where we are (seamless).
    // Back: replay that step's part from its start.
    _playPart(widget.stage, fromStart: widget.stage < oldWidget.stage);
  }

  /// Plays until the end of [stage]'s part, then holds on that frame.
  Future<void> _playPart(int stage, {required bool fromStart}) async {
    final (:start, :end) = CinematicBackdrop.partFor(
      stage,
      _controller.value.duration,
    );

    _stopAt?.cancel();
    if (fromStart) await _controller.seekTo(start);
    final position = fromStart ? start : _controller.value.position;
    final remaining = end - position;
    if (remaining <= Duration.zero) {
      _playing = false;
      await _controller.pause();
      return;
    }
    _playing = true;
    await _controller.play();
    _stopAt = Timer(remaining, () {
      _playing = false;
      _controller.pause(); // hold on the last frame of this part
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_ready) return;
    if (state == AppLifecycleState.resumed) {
      // Finish the part that was playing when the app went away.
      if (_playing) _playPart(widget.stage, fromStart: false);
    } else {
      _stopAt?.cancel();
      _controller.pause();
    }
  }

  @override
  void dispose() {
    _stopAt?.cancel();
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
      duration: const Duration(milliseconds: 400),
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
