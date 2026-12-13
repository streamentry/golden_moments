// A living picture: one full-set scene (Rocky bay) with sound and movement,
// shown at the whole-scene step of its play in the Moments redesign
// (product owner Tuấn, 2026-12-13). The bare developer screen
// (--dart-define=GM_LIVE_SCENE_PILOT=true) is not for release: its labels
// are not localized.
//
// The picture is ten layers split by Nano Banana 3 (sky to near plants).
// Each layer has a depth: the camera drifts and breathes, so near layers
// travel further than far ones (parallax). Grass, flowers and branches bend
// on a mesh from their roots; only the sea layer runs a shader.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Shows Rocky bay as a living picture in the app: on with the Moments
/// redesign.
const bool gmLiveScene = gmRedesign;

/// Opens the bare live-scene pilot instead of the app (developer flag).
const bool gmLiveScenePilot = bool.fromEnvironment('GM_LIVE_SCENE_PILOT');

const _dir = 'assets/live/seaside-bay';
const _audioDir = 'live/seaside-bay';

/// How far each layer travels with the camera (0 = still, 1 = nearest).
const _depth = <String, double>{
  'sky': 0,
  'distance': 0.08,
  'sea': 0.2,
  'buoy': 0.25,
  'dolphin': 0.23,
  'beach': 0.4,
  'foreground': 0.7,
  'grass': 0.85,
  'flowers': 1,
  'branches': 1,
};

const _birds = [
  ('bird_gull_a.m4a', 3),
  ('bird_gull_b.m4a', 3),
  ('bird_gull_c.m4a', 2),
  ('bird_song_a.m4a', 1),
  ('bird_song_b.m4a', 1),
  ('bird_sparrow_a.m4a', 1),
];

/// Whether [sceneId] has a living version (sound and movement) to show in
/// place of its still full picture. Only Rocky bay so far, behind the flag.
bool hasLiveScene(String sceneId) => gmLiveScene && sceneId == 'seaside-bay';

/// The living picture of a scene: layered parallax, wind in the plants,
/// sea and shore, the dolphin, with music, waves and birds. Fills its box
/// like a cover-fit picture; shows [fallback] while the layers load.
class LiveScene extends StatefulWidget {
  const new({
    super.key,
    this.fallback,
    this.soundOn = true,
    this.motionOn = true,
  });

  final ImageProvider? fallback;
  final bool soundOn;
  final bool motionOn;

  @override
  State<LiveScene> createState() => _LiveSceneState();
}

class _LiveSceneState extends State<LiveScene>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker;
  final _rng = math.Random();

  ui.FragmentProgram? _program;
  ui.FragmentProgram? _shore;
  _Scene? _scene;

  final _bgm = AudioPlayer();
  final _amb = AudioPlayer();
  final _sfx = AudioPlayer();
  final _birdPlayers = [AudioPlayer(), AudioPlayer()];
  int _nextBirdPlayer = 0;
  Timer? _fade;
  bool get _soundOn => widget.soundOn;
  bool get _motionOn => widget.motionOn;

  double _nextJump = 6;
  double? _jumpStart;
  bool _splashInPlayed = false;
  int _jumpSeed = 0;
  double _nextBird = 4;
  double? _shownAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick)..start();
    unawaited(_load());
    unawaited(_startAudio());
  }

  Future<void> _load() async {
    final program = await ui.FragmentProgram.fromAsset('shaders/live_sea.frag');
    final shore = await ui.FragmentProgram.fromAsset('shaders/live_shore.frag');
    final scene = await _Scene.load();
    if (!mounted) {
      scene.dispose();
      return;
    }
    setState(() {
      _program = program;
      _shore = shore;
      _scene = scene;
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
    for (final p in _birdPlayers) {
      await p.setReleaseMode(ReleaseMode.stop);
    }
    if (!mounted || !_soundOn) return;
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
    if (_scene == null) return;
    // The clock starts when the picture shows, so the first leap is seen.
    final now = elapsed.inMicroseconds / 1e6;
    final t = now - (_shownAt ??= now);
    _time.value = t;
    if (t >= _nextBird) {
      _nextBird = t + 9 + _rng.nextDouble() * 16; // every 9-25 s
      _playBird();
    }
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
      if (u >= 0.86 && !_splashInPlayed) {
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

  /// A bird call now and then: a different call, loudness and side each time.
  void _playBird() {
    if (!_soundOn) return;
    final total = _birds.fold<int>(0, (s, b) => s + b.$2);
    var pick = _rng.nextInt(total);
    var file = _birds.first.$1;
    for (final (f, w) in _birds) {
      if (pick < w) {
        file = f;
        break;
      }
      pick -= w;
    }
    final player = _birdPlayers[_nextBirdPlayer];
    _nextBirdPlayer = (_nextBirdPlayer + 1) % _birdPlayers.length;
    final volume = 0.15 + _rng.nextDouble() * 0.55;
    final balance = (_rng.nextDouble() * 2 - 1) * 0.7;
    unawaited(
      player.play(
        AssetSource('$_audioDir/$file'),
        volume: volume,
        balance: balance,
      ),
    );
  }

  @override
  void didUpdateWidget(LiveScene old) {
    super.didUpdateWidget(old);
    if (old.soundOn == widget.soundOn) return;
    _fadeTo(_soundOn ? 1 : 0, Duration(seconds: _soundOn ? 2 : 1));
    if (!_soundOn) {
      for (final p in _birdPlayers) {
        unawaited(p.stop());
      }
    }
  }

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
    for (final p in [_bgm, _amb, _sfx, ..._birdPlayers]) {
      unawaited(p.dispose());
    }
    _time.dispose();
    _scene?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final program = _program;
    final shore = _shore;
    final scene = _scene;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final fallback = widget.fallback;
    if (program == null || shore == null || scene == null) {
      return fallback == null
          ? const SizedBox.expand()
          : Image(image: fallback, fit: BoxFit.cover);
    }
    return CustomPaint(
      size: Size.infinite,
      painter: _ScenePainter(
        sea: program.fragmentShader(),
        shore: shore.fragmentShader(),
        scene: scene,
        time: _time,
        motion: _motionOn && !reduce,
        jumpStart: () => _jumpStart,
        jumpSeed: () => _jumpSeed,
      ),
    );
  }
}

/// Developer screen: the living picture alone with Sound and Moving
/// switches (`--dart-define=GM_LIVE_SCENE_PILOT=true`).
class LiveScenePilot extends StatefulWidget {
  const new({super.key});

  @override
  State<LiveScenePilot> createState() => _LiveScenePilotState();
}

class _LiveScenePilotState extends State<LiveScenePilot> {
  bool _soundOn = true;
  bool _motionOn = true;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = _motionOn && !reduce;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          LiveScene(soundOn: _soundOn, motionOn: _motionOn),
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
                      onPressed: () => setState(() => _soundOn = !_soundOn),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PilotButton(
                      icon: motion ? Icons.waves : Icons.pause,
                      label: motion ? 'Moving' : 'Still',
                      onPressed: reduce
                          ? null
                          : () => setState(() => _motionOn = !_motionOn),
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

class _Layer {
  new(this.name, this.image, this.box);

  final String name;
  final ui.Image image;

  /// Where the cropped image sits on the full canvas, in canvas pixels.
  final Rect box;
}

class _Scene {
  new(this.canvas, this.layers, this.water);

  final Size canvas;
  final Map<String, _Layer> layers;

  /// Shallow water on the beach layer (same box): R waterline distance,
  /// G ripple mask.
  final ui.Image water;

  static Future<ui.Image> _image(String name) async {
    final data = await rootBundle.load('$_dir/$name');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  static Future<_Scene> load() async {
    final meta = jsonDecode(
      await rootBundle.loadString('$_dir/layers.json'),
    ) as Map<String, dynamic>;
    final size = (meta['canvas'] as List).cast<num>();
    final entries = (meta['layers'] as List).cast<Map<String, dynamic>>();
    final layers = await Future.wait(
      entries.map((e) async {
        final name = e['name'] as String;
        final b = (e['box'] as List).cast<num>();
        return _Layer(
          name,
          await _image('layer_$name.webp'),
          Rect.fromLTWH(
            b[0].toDouble(),
            b[1].toDouble(),
            b[2].toDouble(),
            b[3].toDouble(),
          ),
        );
      }),
    );
    return _Scene(Size(size[0].toDouble(), size[1].toDouble()), {
      for (final l in layers) l.name: l,
    }, await _image('water_beach.png'));
  }

  void dispose() {
    for (final l in layers.values) {
      l.image.dispose();
    }
    water.dispose();
  }
}

/// The dolphin leaps out to the right of where it is painted, arcs over and
/// dives back in to the left, in [duration] seconds. Canvas pixels.
abstract final class _Dolphin {
  static const duration = 3.0;
  static const afterglow = 2.2; // ripples settle
  static const waterline = 842.0;

  static ({Offset centre, double angle}) pose(Rect painted, double u) {
    final dx = 230 + (10 - 230) * u;
    final dy = 120 - 4 * 170 * u * (1 - u);
    final angle = 0.35 + (-0.95 - 0.35) * u;
    return (centre: painted.center + Offset(dx, dy), angle: angle);
  }

  static Offset exitPoint(Rect painted) =>
      Offset(painted.center.dx + 200, waterline);
  static Offset entryPoint(Rect painted) =>
      Offset(painted.center.dx + 10, waterline);
}

/// A gust of wind: three slow waves, travelling across the picture.
double _gust(double t, double x, double period) {
  const tau = math.pi * 2;
  return 0.6 * math.sin(tau * t / period + x * 0.004) +
      0.3 * math.sin(tau * t / (period * 0.47) + x * 0.011 + 1.3) +
      0.25 * math.sin(tau * t / (period * 2.3) + 0.7);
}

typedef _View = ({double scale, Offset origin});

class _ScenePainter extends CustomPainter {
  new({
    required this.sea,
    required this.shore,
    required this.scene,
    required this.time,
    required this.motion,
    required this.jumpStart,
    required this.jumpSeed,
  }) : super(repaint: time);

  final ui.FragmentShader sea;
  final ui.FragmentShader shore;
  final _Scene scene;
  final ValueNotifier<double> time;
  final bool motion;
  final double? Function() jumpStart;
  final int Function() jumpSeed;

  static const double _tau = math.pi * 2;
  static const double _overscan = 1.13; // room for near layers to travel
  final _paint = Paint()..filterQuality = FilterQuality.medium;

  @override
  void paint(Canvas canvas, Size size) {
    final t = motion ? time.value : 0.0;
    final m = motion ? 1.0 : 0.0;
    final c = scene.canvas;
    final s =
        math.max(size.width / c.width, size.height / c.height) * _overscan;
    final screenCentre = size.center(Offset.zero);
    final canvasCentre = c.center(Offset.zero);

    // Camera: a slow drift sideways and up, and a slow breath in and out.
    final cam = Offset(
      math.sin(_tau * t / 22) * size.width * 0.028,
      math.sin(_tau * t / 15 + 0.6) * size.height * 0.0053,
    );
    final breath = 0.5 - 0.5 * math.cos(_tau * t / 30);

    // Canvas pixels -> screen for a layer at depth d.
    _View view(String name) {
      final d = _depth[name]!;
      final k = s * (1 + 0.0093 * d * breath * m);
      final o = screenCentre - canvasCentre * k + cam * d * m;
      return (scale: k, origin: o);
    }

    canvas
      ..save()
      ..clipRect(Offset.zero & size);

    final l = scene.layers;
    _sky(canvas, l['sky']!, view('sky'), t);
    _rigid(canvas, l['distance']!, view('distance'));
    _sea(canvas, l['sea']!, view('sea'), t, m);
    _buoy(canvas, l['buoy']!, view('buoy'), t, m);
    _dolphin(canvas, l['dolphin']!, view('dolphin'), size);
    _beach(canvas, l['beach']!, view('beach'), t, m);
    _rigid(canvas, l['foreground']!, view('foreground'));
    _plants(canvas, l['grass']!, view('grass'), t, m, 26);
    _plants(canvas, l['flowers']!, view('flowers'), t, m, 22);
    _branches(canvas, l['branches']!, view('branches'), t, m);
    canvas.restore();
  }

  Rect _dst(_Layer l, _View v) => Rect.fromLTWH(
    v.origin.dx + l.box.left * v.scale,
    v.origin.dy + l.box.top * v.scale,
    l.box.width * v.scale,
    l.box.height * v.scale,
  );

  Rect _src(ui.Image i) =>
      Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble());

  void _rigid(Canvas canvas, _Layer l, _View v) =>
      canvas.drawImageRect(l.image, _src(l.image), _dst(l, v), _paint);

  /// Clouds drift slowly; the sky repeats mirrored so no edge ever shows.
  void _sky(Canvas canvas, _Layer l, _View v, double t) {
    final dst = _dst(l, v);
    final shift = t * 2.2; // canvas px per second
    final matrix = Matrix4.identity()
      ..translateByDouble(dst.left - shift * v.scale, dst.top, 0, 1)
      // The sky is stored smaller than its box; stretch it back.
      ..scaleByDouble(
        v.scale * l.box.width / l.image.width,
        v.scale * l.box.height / l.image.height,
        1,
        1,
      );
    final paint = Paint()
      ..shader = ImageShader(
        l.image,
        TileMode.mirror,
        TileMode.clamp,
        matrix.storage,
        filterQuality: FilterQuality.medium,
      );
    canvas.drawRect(dst.inflate(40), paint);
  }

  void _sea(Canvas canvas, _Layer l, _View v, double t, double m) {
    final dst = _dst(l, v);
    sea
      ..setFloat(0, dst.left)
      ..setFloat(1, dst.top)
      ..setFloat(2, dst.width)
      ..setFloat(3, dst.height)
      ..setFloat(4, t)
      ..setFloat(5, m)
      ..setImageSampler(0, l.image);
    canvas.drawRect(dst, Paint()..shader = sea);
  }

  void _beach(Canvas canvas, _Layer l, _View v, double t, double m) {
    final dst = _dst(l, v);
    shore
      ..setFloat(0, dst.left)
      ..setFloat(1, dst.top)
      ..setFloat(2, dst.width)
      ..setFloat(3, dst.height)
      ..setFloat(4, t)
      ..setFloat(5, m)
      ..setImageSampler(0, l.image)
      ..setImageSampler(1, scene.water);
    canvas.drawRect(dst, Paint()..shader = shore);
  }

  /// The buoy bobs every 3 s and leans a little with the swell.
  void _buoy(Canvas canvas, _Layer l, _View v, double t, double m) {
    final bob = math.sin(_tau * t / 3) * 4 * m;
    final lean = math.sin(_tau * t / 3 - 0.8) * 0.04 * m;
    final dst = _dst(l, v).shift(Offset(0, bob * v.scale));
    final pivot = dst.bottomCenter - Offset(0, dst.height * 0.25);
    canvas
      ..save()
      ..translate(pivot.dx, pivot.dy)
      ..rotate(lean)
      ..translate(-pivot.dx, -pivot.dy)
      ..drawImageRect(l.image, _src(l.image), dst, _paint)
      ..restore();
  }

  void _dolphin(Canvas canvas, _Layer l, _View v, Size size) {
    final start = jumpStart();
    if (!motion || start == null) return;
    final since = time.value - start;
    Offset toScreen(Offset p) => v.origin + p * v.scale;
    final u = since / _Dolphin.duration;
    if (u <= 1) {
      final pose = _Dolphin.pose(l.box, u);
      final centre = toScreen(pose.centre);
      final waterY = toScreen(const Offset(0, _Dolphin.waterline)).dy;
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(0, 0, size.width, waterY))
        ..translate(centre.dx, centre.dy)
        ..rotate(pose.angle)
        ..drawImageRect(
          l.image,
          _src(l.image),
          Rect.fromCenter(
            center: Offset.zero,
            width: l.box.width * v.scale,
            height: l.box.height * v.scale,
          ),
          _paint,
        )
        ..restore();
    }
    final k = v.scale * 1.6;
    _splash(canvas, toScreen(_Dolphin.exitPoint(l.box)), since, k, jumpSeed());
    _splash(
      canvas,
      toScreen(_Dolphin.entryPoint(l.box)),
      since - _Dolphin.duration * 0.88,
      k,
      jumpSeed() + 7,
    );
  }

  /// Spray and a widening ring where the dolphin breaks the surface.
  void _splash(Canvas canvas, Offset at, double since, double scale, int seed) {
    if (since < 0 || since > 2.4) return;
    final rng = math.Random(seed);
    final drop = Paint();
    if (since < 0.9) {
      for (var i = 0; i < 18; i++) {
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

  /// Grass and flowers bend from their roots (the bottom of the layer):
  /// the higher a point, the further it sways, like a stem in the wind.
  void _plants(
    Canvas canvas,
    _Layer l,
    _View v,
    double t,
    double m,
    double reach,
  ) {
    _mesh(canvas, l, v, (x, y) {
      final h = ((l.box.bottom - y) / l.box.height).clamp(0.0, 1.0);
      final dx = reach * _gust(t, x, 4.6) * m * h * h;
      return Offset(dx, dx.abs() * 0.12 * h);
    });
  }

  /// Branches hang from a trunk off the top-left corner and swing from it.
  void _branches(Canvas canvas, _Layer l, _View v, double t, double m) {
    const pivot = Offset(-80, -60);
    final maxR = (l.box.bottomRight - pivot).distance;
    _mesh(canvas, l, v, (x, y) {
      final p = Offset(x, y) - pivot;
      final r = p.distance / maxR;
      final a = 0.018 * _gust(t, 0, 5.8) * m * math.pow(r, 1.4);
      final rotated = Offset(
        p.dx * math.cos(a) - p.dy * math.sin(a),
        p.dx * math.sin(a) + p.dy * math.cos(a),
      );
      // Leaves flutter a touch on their own.
      final flutter = math.sin(t * 3.1 + x * 0.05 + y * 0.03) * 1.6 * r * m;
      return rotated - p + Offset(flutter, flutter * 0.5);
    });
  }

  /// Draws a layer through a grid; [move] gives each grid point's offset in
  /// canvas pixels, so the picture bends as a whole, never ripples.
  void _mesh(
    Canvas canvas,
    _Layer l,
    _View v,
    Offset Function(double x, double y) move,
  ) {
    const cols = 20;
    const rows = 20;
    final positions = Float32List((cols + 1) * (rows + 1) * 2);
    final uvs = Float32List(positions.length);
    var i = 0;
    for (var r = 0; r <= rows; r++) {
      for (var q = 0; q <= cols; q++) {
        final u = q / cols;
        final w = r / rows;
        final x = l.box.left + u * l.box.width;
        final y = l.box.top + w * l.box.height;
        final d = move(x, y);
        positions[i] = v.origin.dx + (x + d.dx) * v.scale;
        positions[i + 1] = v.origin.dy + (y + d.dy) * v.scale;
        uvs[i] = u * l.image.width;
        uvs[i + 1] = w * l.image.height;
        i += 2;
      }
    }
    final indices = Uint16List(cols * rows * 6);
    var k = 0;
    for (var r = 0; r < rows; r++) {
      for (var q = 0; q < cols; q++) {
        final a = r * (cols + 1) + q;
        final b = a + 1;
        final c = a + cols + 1;
        final d = c + 1;
        indices.setAll(k, [a, b, c, b, d, c]);
        k += 6;
      }
    }
    final vertices = ui.Vertices.raw(
      VertexMode.triangles,
      positions,
      textureCoordinates: uvs,
      indices: indices,
    );
    final paint = Paint()
      ..shader = ImageShader(
        l.image,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      );
    canvas.drawVertices(vertices, BlendMode.srcOver, paint);
    vertices.dispose();
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.motion != motion || old.scene != scene;
}
