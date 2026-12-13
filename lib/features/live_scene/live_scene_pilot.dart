// A living picture: a full-set scene with sound and movement, shown at the
// whole-scene step of its play in the Moments redesign (product owner Tuấn,
// 2026-12-13). The bare developer screen
// (--dart-define=GM_LIVE_SCENE_PILOT=true) is not for release: its labels
// are not localized.
//
// A scene is a stack of layers split by Nano Banana 3 (sky to near plants),
// bundled in assets/live/<id>/ with a scene.json saying how each layer
// moves (see live_scene_spec.dart). Each layer has a depth: the camera
// drifts and breathes, so near layers travel further than far ones
// (parallax). Plants bend on a mesh from their roots; only water layers run
// a shader.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/live_scene/live_scene_spec.dart';
import 'package:material_ui/material_ui.dart';

/// Shows living pictures in the app: on with the Moments redesign.
const bool gmLiveScene = gmRedesign;

/// Opens the bare live-scene pilot instead of the app (developer flag).
const bool gmLiveScenePilot = bool.fromEnvironment('GM_LIVE_SCENE_PILOT');

/// Whether [sceneId] has a living version (sound and movement) to show in
/// place of its still full picture: its scene.json is bundled
/// ([LiveSceneCatalog]), and living pictures are [enabled].
bool hasLiveScene(String sceneId, {bool enabled = gmLiveScene}) =>
    enabled && LiveSceneCatalog.ids.contains(sceneId);

/// The living picture of a scene: layered parallax, wind in the plants,
/// sea and shore, the dolphin, with music, waves and birds. Fills its box
/// like a cover-fit picture; shows [fallback] while the layers load.
class LiveScene extends StatefulWidget {
  const new({
    required this.sceneId,
    super.key,
    this.fallback,
    this.soundOn = true,
    this.motionOn = true,
  });

  /// The scene whose `assets/live/<id>/` folder to play.
  final String sceneId;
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

  String get _audioDir => liveSceneDir(widget.sceneId).substring(7);

  double _nextJump = 0;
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
  }

  /// Loads the picture, then starts its sound. If the scene cannot be read,
  /// the still [LiveScene.fallback] stays.
  Future<void> _load() async {
    final _Scene scene;
    final ui.FragmentProgram program;
    final ui.FragmentProgram shore;
    try {
      program = await ui.FragmentProgram.fromAsset('shaders/live_sea.frag');
      shore = await ui.FragmentProgram.fromAsset('shaders/live_shore.frag');
      scene = await _Scene.load(widget.sceneId);
    } on Object catch (error) {
      debugPrint('Living picture ${widget.sceneId} unavailable: $error');
      return;
    }
    if (!mounted) {
      scene.dispose();
      return;
    }
    setState(() {
      _program = program;
      _shore = shore;
      _scene = scene;
      _nextJump = scene.spec.leaper?.leap?.firstSeconds ?? 0;
    });
    await _startAudio(scene.spec);
  }

  Future<void> _startAudio(LiveSceneSpec spec) async {
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    for (final (player, file) in [(_bgm, spec.bgm), (_amb, spec.ambience)]) {
      if (file == null || !mounted) continue;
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
    final scene = _scene;
    if (scene == null) return;
    final spec = scene.spec;
    // The clock starts when the picture shows, so the first leap is seen.
    final now = elapsed.inMicroseconds / 1e6;
    final t = now - (_shownAt ??= now);
    _time.value = t;
    if (t >= _nextBird) {
      _nextBird =
          t +
          spec.accentEveryMin +
          _rng.nextDouble() * (spec.accentEveryMax - spec.accentEveryMin);
      _playAccent(spec);
    }
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final leap = spec.leaper?.leap;
    if (!_motionOn || reduce || leap == null) return;
    if (_jumpStart == null && t >= _nextJump) {
      _jumpStart = t;
      _jumpSeed = _rng.nextInt(1 << 20);
      _splashInPlayed = false;
      _playSfx(leap.soundOut);
    }
    final start = _jumpStart;
    if (start != null) {
      final u = (t - start) / leap.duration;
      if (u >= 0.86 && !_splashInPlayed) {
        _splashInPlayed = true;
        _playSfx(leap.soundIn);
      }
      if (t - start > leap.duration + _leapAfterglow) {
        _jumpStart = null;
        _nextJump =
            t +
            leap.everyMin +
            _rng.nextDouble() * (leap.everyMax - leap.everyMin);
      }
    }
  }

  void _playSfx(String? file) {
    if (!_soundOn || file == null) return;
    unawaited(_sfx.play(AssetSource('$_audioDir/$file')));
  }

  /// A sound now and then (a bird call): a different call, loudness and
  /// side each time.
  void _playAccent(LiveSceneSpec spec) {
    final accents = spec.accents;
    if (!_soundOn || accents.isEmpty) return;
    final total = accents.fold<int>(0, (s, a) => s + a.weight);
    if (total <= 0) return;
    var pick = _rng.nextInt(total);
    var file = accents.first.file;
    for (final a in accents) {
      if (pick < a.weight) {
        file = a.file;
        break;
      }
      pick -= a.weight;
    }
    final player = _birdPlayers[_nextBirdPlayer];
    _nextBirdPlayer = (_nextBirdPlayer + 1) % _birdPlayers.length;
    final volume =
        spec.accentVolumeMin +
        _rng.nextDouble() * (spec.accentVolumeMax - spec.accentVolumeMin);
    final balance = (_rng.nextDouble() * 2 - 1) * spec.accentBalance;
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
          LiveScene(
            sceneId: 'seaside-bay',
            soundOn: _soundOn,
            motionOn: _motionOn,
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
  new(this.spec, this.canvas, this.layers, this.water);

  final LiveSceneSpec spec;
  final Size canvas;
  final Map<String, _Layer> layers;

  /// Water fields of shore layers, by layer name: B sand, G ripples,
  /// R waterline distance; same box as the layer.
  final Map<String, ui.Image> water;

  static Future<ui.Image> _image(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Future<_Scene> load(String sceneId) async {
    final dir = liveSceneDir(sceneId);
    final spec = LiveSceneSpec.fromJson(
      jsonDecode(await rootBundle.loadString('$dir/scene.json'))
          as Map<String, dynamic>,
    );
    final meta = jsonDecode(
      await rootBundle.loadString('$dir/layers.json'),
    ) as Map<String, dynamic>;
    final size = (meta['canvas'] as List).cast<num>();
    final boxes = <String, Rect>{
      for (final e in (meta['layers'] as List).cast<Map<String, dynamic>>())
        e['name'] as String: () {
          final b = (e['box'] as List).cast<num>();
          return Rect.fromLTWH(
            b[0].toDouble(),
            b[1].toDouble(),
            b[2].toDouble(),
            b[3].toDouble(),
          );
        }(),
    };
    for (final l in spec.layers) {
      if (!boxes.containsKey(l.name)) {
        throw FormatException('layers.json has no box for "${l.name}"');
      }
    }
    final layers = await Future.wait(
      spec.layers.map(
        (l) async => _Layer(
          l.name,
          await _image('$dir/layer_${l.name}.webp'),
          boxes[l.name]!,
        ),
      ),
    );
    final water = <String, ui.Image>{
      for (final l in spec.layers)
        if (l.water case final file?) l.name: await _image('$dir/$file'),
    };
    return _Scene(spec, Size(size[0].toDouble(), size[1].toDouble()), {
      for (final l in layers) l.name: l,
    }, water);
  }

  void dispose() {
    for (final l in layers.values) {
      l.image.dispose();
    }
    for (final w in water.values) {
      w.dispose();
    }
  }
}

/// Ripples settle for this long after a leap ends, in seconds.
const _leapAfterglow = 2.2;

/// A gust of wind: three slow waves, travelling across the picture.
double _gust(double t, double x, double period) {
  const tau = math.pi * 2;
  return 0.6 * math.sin(tau * t / period + x * 0.004) +
      0.3 * math.sin(tau * t / (period * 0.47) + x * 0.011 + 1.3) +
      0.25 * math.sin(tau * t / (period * 2.3) + 0.7);
}

/// Where a neck is in its cycle at [t] seconds: -1 to 1 for a sway or a
/// look (a look holds each side and turns in about a second), 0 to 1 for a
/// reach (resting at 0 for half the cycle).
@visibleForTesting
double liveNeckSway(double t, LiveNeck n) {
  final s = math.sin(math.pi * 2 * (t / n.periodSeconds + n.phase));
  switch (n.shape) {
    case LiveNeckShape.sway:
      return s;
    case LiveNeckShape.look:
      const k = 3.0;
      return _tanh(k * s) / _tanh(k);
    case LiveNeckShape.reach:
      return s <= 0 ? 0 : s * s;
  }
}

/// How much of the head's travel a point [h] up the layer (0 bottom, 1 top)
/// takes: none below [root], all at the top, easing in between.
@visibleForTesting
double liveNeckWeight(double h, double root) {
  if (h <= root) return 0;
  final u = ((h - root) / (1 - root)).clamp(0.0, 1.0);
  return u * u * (3 - 2 * u);
}

double _tanh(double x) {
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

/// How far ring [k] of [r] has spread at [t] seconds: 0 just born, 1 gone.
@visibleForTesting
double liveRingAge(double t, LiveRings r, int k) =>
    (t / r.periodSeconds + k / r.count) % 1;

/// Where a hovering layer is, in canvas pixels from where it is painted, at
/// [t] seconds with motion [m] (0 still, 1 full): a slow figure of eight
/// (12 s, 9 px across, 4 px up and down), level, with a 0.5 px buzz.
@visibleForTesting
Offset liveHoverOffset(double t, double m) {
  const tau = math.pi * 2;
  final x = 9 * math.sin(tau * t / 12);
  final y = 4 * math.sin(tau * t / 6) + 0.5 * math.sin(tau * t * 7);
  return Offset(x, y) * m;
}

/// A repeatable number from 0 to below 1 for a pair of ints, so effects
/// need no stored state and look the same on every frame.
double _hash(int a, int b) {
  var h = (a * 374761393 + b * 668265263) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  h ^= h >> 16;
  return (h & 0xffffff) / 0x1000000;
}

/// One soft round of steam, dust or light, in canvas pixels.
typedef LiveBlob = ({Offset centre, double radius, double alpha});

/// The puffs of [s] at [t] seconds: each is born near [LiveSmoke.at], slows
/// as it travels, wanders across its path, grows and fades away.
@visibleForTesting
List<LiveBlob> liveSmokePuffs(LiveSmoke s, double t) {
  final len = s.travel.distance;
  final across = len == 0
      ? const Offset(1, 0)
      : Offset(-s.travel.dy, s.travel.dx) / len;
  return [
    for (var i = 0; i < s.count; i++)
      () {
        final cycle = t / s.periodSeconds + i / s.count;
        final gen = cycle.floor();
        final u = cycle - gen;
        final start =
            s.at +
            Offset(
              (_hash(i, gen) * 2 - 1) * s.spread.dx,
              (_hash(i + 101, gen) * 2 - 1) * s.spread.dy,
            );
        final ease = 1 - (1 - u) * (1 - u);
        final wander =
            math.sin(math.pi * 2 * (u * 0.8 + _hash(i + 211, gen))) *
            s.sway *
            u;
        return (
          centre: start + s.travel * ease + across * wander,
          radius: s.radiusFrom + (s.radiusTo - s.radiusFrom) * math.sqrt(u),
          alpha:
              s.opacity *
              (u / 0.18).clamp(0.0, 1.0) *
              math.pow(1 - u, 1.4).toDouble(),
        );
      }(),
  ];
}

/// The motes of [d] at [t] seconds: each starts somewhere in the beam,
/// drifts, wanders a little and glows in and out over its life (slowly:
/// never a flicker).
@visibleForTesting
List<LiveBlob> liveDustMotes(LiveDust d, double t) {
  var box = Rect.fromPoints(d.area.first, d.area.first);
  for (final p in d.area) {
    box = box.expandToInclude(Rect.fromPoints(p, p));
  }
  final motes = <LiveBlob>[];
  for (var i = 0; i < d.count; i++) {
    final cycle = t / d.lifeSeconds + _hash(i, 7);
    final gen = cycle.floor();
    final u = cycle - gen;
    Offset? start;
    for (var k = 0; k < 8 && start == null; k++) {
      final p = Offset(
        box.left + _hash(i * 8 + k, gen) * box.width,
        box.top + _hash(i * 8 + k + 5000, gen) * box.height,
      );
      if (d.contains(p)) start = p;
    }
    if (start == null) continue;
    final h = _hash(i + 333, gen);
    final wander = Offset(
      math.sin(math.pi * 2 * (t / 7.3 + h)),
      0.6 * math.sin(math.pi * 2 * (t / 5.1 + h * 1.7)),
    );
    motes.add((
      centre: start + d.drift * u + wander * d.wander,
      radius: d.sizeFrom + (d.sizeTo - d.sizeFrom) * h,
      alpha:
          d.opacity *
          math.sin(math.pi * u) *
          (0.8 + 0.2 * math.sin(math.pi * 2 * (t / 2.7 + h))),
    ));
  }
  return motes;
}

/// Whether the flock of [b] is crossing at [t] seconds: how far along
/// (0–1) and which crossing it is, or null between crossings.
@visibleForTesting
({double u, int flight})? liveBirdsFlight(LiveBirds b, double t) {
  var start = b.firstSeconds;
  var k = 0;
  while (start + b.durationSeconds < t) {
    start += b.everyMin + _hash(k, 31) * (b.everyMax - b.everyMin);
    k++;
  }
  if (t < start) return null;
  return (u: (t - start) / b.durationSeconds, flight: k);
}

/// Where each bird of [b] is, [u] of the way through [flight]: the leader
/// first, the others behind it in a V, a little higher or lower each time.
@visibleForTesting
List<Offset> liveBirdPositions(LiveBirds b, double u, int flight) {
  final path = b.to - b.from;
  final len = path.distance;
  final dir = len == 0 ? const Offset(1, 0) : path / len;
  final across = Offset(-dir.dy, dir.dx);
  final lead =
      Offset.lerp(b.from, b.to, u)! -
      Offset(0, b.arc * 4 * u * (1 - u)) +
      Offset(0, (_hash(flight, 57) - 0.5) * b.spacing * 2);
  return [
    for (var j = 0; j < b.count; j++)
      lead -
          dir * (b.spacing * ((j + 1) ~/ 2)) +
          across * ((j.isOdd ? 1 : -1) * b.spacing * 0.6 * ((j + 1) ~/ 2)),
  ];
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
    final spec = scene.spec;
    final cam = Offset(
      math.sin(_tau * t / 22) * size.width * spec.driftX,
      math.sin(_tau * t / 15 + 0.6) * size.height * spec.driftY,
    );
    final breath = 0.5 - 0.5 * math.cos(_tau * t / 30);

    // Canvas pixels -> screen for a layer at depth d.
    _View view(double d) {
      final k = s * (1 + spec.breath * d * breath * m);
      final o = screenCentre - canvasCentre * k + cam * d * m;
      return (scale: k, origin: o);
    }

    canvas
      ..save()
      ..clipRect(Offset.zero & size);

    final effects = spec.effects;
    for (final spec in spec.layers) {
      final l = scene.layers[spec.name]!;
      final v = view(spec.depth);
      if (spec.rings case final r? when m > 0) _ripples(canvas, r, v, t);
      switch (spec.motion) {
        case LiveMotion.skyDrift:
          _sky(canvas, l, v, t);
        case LiveMotion.rigid:
          _rigid(canvas, l, v);
        case LiveMotion.waterShader:
          _sea(canvas, l, v, t, m);
        case LiveMotion.shoreShader:
          _beach(canvas, l, scene.water[spec.name]!, v, t, m);
        case LiveMotion.bob:
          _buoy(canvas, l, spec, v, t, m);
        case LiveMotion.hover:
          final dst = _dst(l, v).shift(liveHoverOffset(t, m) * v.scale);
          canvas.drawImageRect(l.image, _src(l.image), dst, _paint);
        case LiveMotion.leap:
          _dolphin(canvas, l, spec.leap!, v, size);
        case LiveMotion.bend:
          _plants(canvas, l, v, t, m, spec.bendPx);
        case LiveMotion.sway:
          _branches(canvas, l, spec.pivot, v, t, m);
        case LiveMotion.neck:
          _neck(canvas, l, spec.neck!, v, t, m);
      }
      if (m > 0) {
        for (final fx in effects) {
          if (fx.after == spec.name) _effect(canvas, fx, v, t);
        }
      }
    }
    canvas.restore();
  }

  /// Steam, dust or a flock, in front of the layer it is drawn after and
  /// moving with it. Only drawn while the picture moves.
  void _effect(Canvas canvas, LiveEffect fx, _View v, double t) {
    Offset at(Offset p) => v.origin + p * v.scale;
    switch (fx) {
      case LiveSmoke():
        for (final puff in liveSmokePuffs(fx, t)) {
          if (puff.alpha < 0.004) continue;
          final c = at(puff.centre);
          final r = puff.radius * v.scale;
          canvas.drawCircle(
            c,
            r,
            Paint()
              ..shader = ui.Gradient.radial(
                c,
                r,
                [
                  fx.color.withValues(alpha: puff.alpha),
                  fx.color.withValues(alpha: puff.alpha * 0.45),
                  fx.color.withValues(alpha: 0),
                ],
                const [0, 0.5, 1],
              ),
          );
        }
      case LiveDust():
        for (final mote in liveDustMotes(fx, t)) {
          if (mote.alpha < 0.004) continue;
          final r = mote.radius * v.scale;
          canvas.drawCircle(
            at(mote.centre),
            r,
            Paint()
              ..color = fx.color.withValues(alpha: mote.alpha)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.8),
          );
        }
      case LiveBirds():
        final flight = liveBirdsFlight(fx, t);
        if (flight == null) return;
        final u = flight.u;
        final fade = (math.min(u, 1 - u) / 0.12).clamp(0.0, 1.0);
        final w = fx.size * v.scale / 2;
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = math.max(1, fx.size * v.scale * 0.11)
          ..color = fx.color.withValues(alpha: fx.opacity * fade);
        final birds = liveBirdPositions(fx, u, flight.flight);
        for (var j = 0; j < birds.length; j++) {
          final c = at(birds[j]);
          final flap = math.sin(_tau * (t / fx.flapSeconds + j * 0.17));
          final tip = -flap * w * 0.5;
          canvas.drawPath(
            Path()
              ..moveTo(c.dx - w, c.dy + tip)
              ..quadraticBezierTo(c.dx - w * 0.4, c.dy - w * 0.3, c.dx, c.dy)
              ..quadraticBezierTo(
                c.dx + w * 0.4,
                c.dy - w * 0.3,
                c.dx + w,
                c.dy + tip,
              ),
            paint,
          );
        }
    }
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

  void _beach(
    Canvas canvas,
    _Layer l,
    ui.Image water,
    _View v,
    double t,
    double m,
  ) {
    final dst = _dst(l, v);
    shore
      ..setFloat(0, dst.left)
      ..setFloat(1, dst.top)
      ..setFloat(2, dst.width)
      ..setFloat(3, dst.height)
      ..setFloat(4, t)
      ..setFloat(5, m)
      ..setImageSampler(0, l.image)
      ..setImageSampler(1, water);
    canvas.drawRect(dst, Paint()..shader = shore);
  }

  /// A floating thing rises and falls with the swell and leans a little
  /// (Rocky bay's buoy by default; see [LiveLayer.bobPx]).
  void _buoy(
    Canvas canvas,
    _Layer l,
    LiveLayer spec,
    _View v,
    double t,
    double m,
  ) {
    final bob = math.sin(_tau * t / spec.bobPeriod) * spec.bobPx * m;
    final lean = math.sin(_tau * t / spec.bobPeriod - 0.8) * spec.bobLean * m;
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

  void _dolphin(Canvas canvas, _Layer l, LiveLeap leap, _View v, Size size) {
    final start = jumpStart();
    if (!motion || start == null) return;
    final since = time.value - start;
    Offset toScreen(Offset p) => v.origin + p * v.scale;
    final u = since / leap.duration;
    if (u <= 1) {
      final pose = leap.pose(l.box, u);
      final centre = toScreen(pose.centre);
      final waterY = toScreen(Offset(0, leap.waterline)).dy;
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
    _splash(canvas, toScreen(leap.exitPoint(l.box)), since, k, jumpSeed());
    _splash(
      canvas,
      toScreen(leap.entryPoint(l.box)),
      since - leap.duration * 0.88,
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

  /// A neck bends from its base (the bottom of the layer, which stays still):
  /// the head travels furthest, along [LiveNeck.dir]; it rides the body's bob.
  void _neck(Canvas canvas, _Layer l, LiveNeck n, _View v, double t, double m) {
    final len = n.dir.distance;
    final dir = len == 0 ? const Offset(1, 0) : n.dir / len;
    final head = dir * (liveNeckSway(t, n) * n.px * m);
    final bob = Offset(
      0,
      math.sin(_tau * t / n.bobPeriodSeconds) * n.bobPx * m,
    );
    _mesh(canvas, l, v, (x, y) {
      return head * liveNeckWeight(n.base.reach(l.box, x, y), n.root) + bob;
    });
  }

  /// Rings spread out from a point and fade, one after another.
  void _ripples(Canvas canvas, LiveRings r, _View v, double t) {
    final centre = v.origin + r.at * v.scale;
    for (var k = 0; k < r.count; k++) {
      final u = liveRingAge(t, r, k);
      final w = r.radius * (0.25 + 0.75 * u) * v.scale;
      final fade = math.pow(1 - u, 1.6).toDouble();
      canvas.drawOval(
        Rect.fromCenter(center: centre, width: w * 2, height: w * 2 * r.squash),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * v.scale
          ..color = gmSurfRaised.withValues(alpha: 0.45 * fade),
      );
    }
  }

  /// Branches hang from a trunk off the top-left corner and swing from it.
  void _branches(
    Canvas canvas,
    _Layer l,
    Offset pivot,
    _View v,
    double t,
    double m,
  ) {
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
