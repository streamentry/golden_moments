// Pilot only (exp/moments-live-scene): one full-set scene with sound and
// movement, opened with --dart-define=GM_LIVE_SCENE=true. Not for release:
// labels are not localized and nothing here is wired into the activity flow.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the live-scene pilot instead of the app (developer flag).
const bool gmLiveScene = bool.fromEnvironment('GM_LIVE_SCENE');

const _dir = 'assets/live/seaside-bay';
const _audioDir = 'live/seaside-bay';

// Scene geometry in image pixels (tools/make_layers.py, sprites.json).
const _imageSize = Size(1024, 1536);
const _buoyRect = Rect.fromLTWH(726, 478, 84, 134);
const _dolphinRect = Rect.fromLTWH(786, 430, 146, 90);
const _waterline = 517.0; // where the dolphin leaves and meets the sea
const _buoyDepth = 0.27;
const _dolphinDepth = 0.25;
const _overscan = 1.03; // hides the edges the parallax would reveal

class LiveScenePilot extends StatefulWidget {
  const new({super.key});

  @override
  State<LiveScenePilot> createState() => _LiveScenePilotState();
}

class _LiveScenePilotState extends State<LiveScenePilot>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker;
  final _rng = math.Random();

  ui.FragmentProgram? _program;
  _SceneImages? _images;

  final _bgm = AudioPlayer();
  final _amb = AudioPlayer();
  final _sfx = AudioPlayer();
  Timer? _fade;
  bool _soundOn = true;
  bool _motionOn = true;

  double _nextJump = 5;
  double? _jumpStart;
  bool _splashInPlayed = false;
  int _jumpSeed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick)..start();
    unawaited(_load());
    unawaited(_startAudio());
  }

  Future<void> _load() async {
    final program = await ui.FragmentProgram.fromAsset(
      'shaders/live_scene.frag',
    );
    final images = await _SceneImages.load();
    if (!mounted) return;
    setState(() {
      _program = program;
      _images = images;
    });
  }

  Future<void> _startAudio() async {
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    for (final (player, file) in [(_bgm, 'bgm.m4a'), (_amb, 'amb.m4a')]) {
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(0);
      await player.play(AssetSource('$_audioDir/$file'));
    }
    await _sfx.setReleaseMode(ReleaseMode.stop);
    if (!mounted) return;
    _fadeTo(1, const Duration(seconds: 2));
  }

  /// Music and ambience fade together (in 2 s, out 1 s).
  void _fadeTo(double target, Duration over) {
    _fade?.cancel();
    const step = Duration(milliseconds: 50);
    final steps = over.inMilliseconds ~/ step.inMilliseconds;
    final start = _bgm.volume;
    var i = 0;
    _fade = Timer.periodic(step, (timer) {
      i++;
      final v = start + (target - start) * (i / steps);
      unawaited(_bgm.setVolume(v));
      unawaited(_amb.setVolume(v));
      if (i >= steps) timer.cancel();
    });
  }

  void _onTick(Duration elapsed) {
    final t = elapsed.inMicroseconds / 1e6;
    _time.value = t;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_motionOn || reduce) return;
    if (_jumpStart == null && t >= _nextJump) {
      _jumpStart = t;
      _jumpSeed = _rng.nextInt(1 << 20);
      _splashInPlayed = false;
      _playSfx('splash_out.m4a');
    }
    final start = _jumpStart;
    if (start != null) {
      final u = (t - start) / _Dolphin.duration;
      if (u >= 0.88 && !_splashInPlayed) {
        _splashInPlayed = true;
        _playSfx('splash_in.m4a');
      }
      if (t - start > _Dolphin.duration + _Dolphin.afterglow) {
        _jumpStart = null;
        _nextJump = t + 30 + _rng.nextDouble() * 20; // 30-50 s
      }
    }
  }

  void _playSfx(String file) {
    if (!_soundOn) return;
    unawaited(_sfx.play(AssetSource('$_audioDir/$file')));
  }

  void _toggleSound() {
    setState(() => _soundOn = !_soundOn);
    _fadeTo(_soundOn ? 1 : 0, Duration(seconds: _soundOn ? 2 : 1));
  }

  void _toggleMotion() => setState(() => _motionOn = !_motionOn);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_bgm.resume());
      unawaited(_amb.resume());
    } else if (state == AppLifecycleState.paused) {
      unawaited(_bgm.pause());
      unawaited(_amb.pause());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _fade?.cancel();
    unawaited(_bgm.dispose());
    unawaited(_amb.dispose());
    unawaited(_sfx.dispose());
    _time.dispose();
    _images?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final program = _program;
    final images = _images;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = _motionOn && !reduce;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (program != null && images != null)
            CustomPaint(
              painter: _ScenePainter(
                shader: program.fragmentShader(),
                images: images,
                time: _time,
                motion: motion,
                jumpStart: () => _jumpStart,
                jumpSeed: () => _jumpSeed,
              ),
            )
          else
            Image.asset(
              'assets/images/scenes/seaside-bay_full.webp',
              fit: BoxFit.cover,
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: _PilotButton(
                      icon: _soundOn ? Icons.volume_up : Icons.volume_off,
                      label: _soundOn ? 'Sound on' : 'Sound off',
                      onPressed: _toggleSound,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PilotButton(
                      icon: motion ? Icons.waves : Icons.pause,
                      label: motion ? 'Moving' : 'Still',
                      onPressed: reduce ? null : _toggleMotion,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PilotButton extends StatelessWidget {
  const new({required this.icon, required this.label, this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        backgroundColor: scheme.surface.withValues(alpha: 0.92),
        minimumSize: const Size.fromHeight(56),
      ),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

class _SceneImages {
  new(this.base, this.fx, this.aux, this.dolphin, this.buoy);

  final ui.Image base;
  final ui.Image fx;
  final ui.Image aux;
  final ui.Image dolphin;
  final ui.Image buoy;

  static Future<ui.Image> _image(String name) async {
    final data = await rootBundle.load('$_dir/$name');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  static Future<_SceneImages> load() async {
    final list = await Future.wait([
      _image('base.webp'),
      _image('fx.png'),
      _image('aux.png'),
      _image('dolphin.png'),
      _image('buoy.png'),
    ]);
    return _SceneImages(list[0], list[1], list[2], list[3], list[4]);
  }

  void dispose() {
    for (final i in [base, fx, aux, dolphin, buoy]) {
      i.dispose();
    }
  }
}

/// The dolphin leaps out to the right of where it is painted, arcs over and
/// dives back in to the left, in [duration] seconds.
abstract final class _Dolphin {
  static const duration = 3.0;
  static const afterglow = 2.2; // ripples settle

  static ({Offset centre, double angle}) pose(double u) {
    final dx = 140 + (20 - 140) * u;
    final dy = 62 - 4 * 92 * u * (1 - u);
    final angle = 0.15 + (-1.1 - 0.15) * u;
    return (centre: _dolphinRect.center + Offset(dx, dy), angle: angle);
  }

  static Offset get exitPoint =>
      Offset(_dolphinRect.center.dx + 140, _waterline);
  static Offset get entryPoint =>
      Offset(_dolphinRect.center.dx + 20, _waterline);
}

class _ScenePainter extends CustomPainter {
  new({
    required this.shader,
    required this.images,
    required this.time,
    required this.motion,
    required this.jumpStart,
    required this.jumpSeed,
  }) : super(repaint: time);

  final ui.FragmentShader shader;
  final _SceneImages images;
  final ValueNotifier<double> time;
  final bool motion;
  final double? Function() jumpStart;
  final int Function() jumpSeed;

  static const double _tau = math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final t = motion ? time.value : 0.0;
    final m = motion ? 1.0 : 0.0;

    // Cover the screen, a little larger so parallax never shows an edge.
    final scale =
        math.max(
          size.width / _imageSize.width,
          size.height / _imageSize.height,
        ) *
        _overscan;
    final w = _imageSize.width * scale;
    final h = _imageSize.height * scale;
    final dest = Rect.fromLTWH(
      (size.width - w) / 2,
      (size.height - h) / 2,
      w,
      h,
    );

    // Camera drift: one slow figure over 24 s.
    final cam = Offset(
      0.007 * math.sin(_tau * t / 24),
      0.0025 * math.sin(_tau * t / 12),
    );

    shader
      ..setFloat(0, dest.left)
      ..setFloat(1, dest.top)
      ..setFloat(2, dest.width)
      ..setFloat(3, dest.height)
      ..setFloat(4, t)
      ..setFloat(5, cam.dx)
      ..setFloat(6, cam.dy)
      ..setFloat(7, m)
      ..setImageSampler(0, images.base)
      ..setImageSampler(1, images.fx)
      ..setImageSampler(2, images.aux);

    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(dest, Paint()..shader = shader);

    Offset toScreen(Offset p) =>
        Offset(dest.left + p.dx * scale, dest.top + p.dy * scale);
    Offset parallax(double depth) => Offset(
      -cam.dx * (depth - 0.35) * m * w,
      -cam.dy * (depth - 0.35) * m * h,
    );
    final paint = Paint()..filterQuality = FilterQuality.medium;

    // Buoy: bobs every 3 s and leans a little.
    final bob = math.sin(_tau * t / 3) * 2.6;
    final lean = math.sin(_tau * t / 3 - 0.8) * 0.035 * m;
    final buoyCentre =
        toScreen(_buoyRect.center + Offset(0, bob * m)) + parallax(_buoyDepth);
    canvas
      ..save()
      ..translate(buoyCentre.dx, buoyCentre.dy)
      ..rotate(lean)
      ..drawImageRect(
        images.buoy,
        Offset.zero &
            Size(images.buoy.width.toDouble(), images.buoy.height.toDouble()),
        Rect.fromCenter(
          center: Offset.zero,
          width: _buoyRect.width * scale,
          height: _buoyRect.height * scale,
        ),
        paint,
      )
      ..restore();

    // Dolphin: a rare leap; between leaps the sea is empty.
    final start = jumpStart();
    if (motion && start != null) {
      final since = time.value - start;
      final off = parallax(_dolphinDepth);
      final u = since / _Dolphin.duration;
      if (u <= 1) {
        final pose = _Dolphin.pose(u);
        final c = toScreen(pose.centre) + off;
        final waterY = toScreen(const Offset(0, _waterline)).dy + off.dy;
        canvas
          ..save()
          ..clipRect(Rect.fromLTRB(0, 0, size.width, waterY))
          ..translate(c.dx, c.dy)
          ..rotate(pose.angle)
          ..drawImageRect(
            images.dolphin,
            Offset.zero &
                Size(
                  images.dolphin.width.toDouble(),
                  images.dolphin.height.toDouble(),
                ),
            Rect.fromCenter(
              center: Offset.zero,
              width: _dolphinRect.width * scale,
              height: _dolphinRect.height * scale,
            ),
            paint,
          )
          ..restore();
      }
      _splash(
        canvas,
        toScreen(_Dolphin.exitPoint) + off,
        since,
        scale,
        jumpSeed(),
      );
      _splash(
        canvas,
        toScreen(_Dolphin.entryPoint) + off,
        since - _Dolphin.duration * 0.9,
        scale,
        jumpSeed() + 7,
      );
    }
    canvas.restore();
  }

  /// Spray and a widening ring where the dolphin breaks the surface.
  void _splash(Canvas canvas, Offset at, double since, double scale, int seed) {
    if (since < 0 || since > 2.4) return;
    final rng = math.Random(seed);
    final drop = Paint()..color = const Color(0xFFFFFFFF);
    if (since < 0.9) {
      for (var i = 0; i < 16; i++) {
        final vx = (rng.nextDouble() - 0.5) * 70;
        final vy = -(60 + rng.nextDouble() * 70);
        final p = Offset(vx * since, vy * since + 0.5 * 260 * since * since);
        if (p.dy > 0) continue;
        final a = (1 - since / 0.9).clamp(0.0, 1.0) * 0.85;
        drop.color = Color.fromRGBO(255, 255, 255, a);
        canvas.drawCircle(
          at + p * scale,
          (1.2 + rng.nextDouble() * 1.8) * scale,
          drop,
        );
      }
    }
    final k = since / 2.4;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * scale
      ..color = Color.fromRGBO(255, 255, 255, (1 - k) * 0.55);
    canvas.drawOval(
      Rect.fromCenter(
        center: at,
        width: (14 + 90 * k) * scale,
        height: (4 + 18 * k) * scale,
      ),
      ring,
    );
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.motion != motion || old.images != images;
}
