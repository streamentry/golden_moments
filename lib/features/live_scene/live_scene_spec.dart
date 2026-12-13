// What a living picture does, read from assets/live/<id>/scene.json.
// The file is written by the designer's scene pipeline (export_scene.py);
// layer boxes stay in layers.json next to it.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// How a layer moves. Each value has a drawing routine in the painter.
enum LiveMotion {
  /// Clouds drift sideways; the layer repeats mirrored.
  skyDrift('sky_drift'),

  /// Moves only with the camera.
  rigid('rigid'),

  /// Ripples and glints through the sea shader.
  waterShader('water_shader'),

  /// Waves wash up the sand through the shore shader and its water field.
  shoreShader('shore_shader'),

  /// Bobs and leans on the swell.
  bob('bob'),

  /// Hangs in the air on a slow figure of eight, level, with a faint buzz
  /// (a dragonfly over the pond).
  hover('hover'),

  /// A neck and head (cut from a body that stays put) that sway from the
  /// base of the neck, now and then turning to look the other way.
  neck('neck'),

  /// Hidden, then now and then leaps out of the water and dives back.
  leap('leap'),

  /// Bends from its roots (the bottom of the layer) in the wind.
  bend('bend'),

  /// Swings from a pivot outside the picture, leaves fluttering.
  sway('sway');

  new(this.key);

  /// The name used in scene.json.
  final String key;

  static LiveMotion parse(String key) => values.firstWhere(
    (m) => m.key == key,
    orElse: () => throw FormatException('Unknown motion "$key"'),
  );
}

/// The leap of an animal out of the water, in canvas pixels, relative to
/// the centre of where it is painted.
@immutable
class LiveLeap {
  const new({
    required this.firstSeconds,
    required this.everyMin,
    required this.everyMax,
    required this.duration,
    required this.waterline,
    required this.fromDx,
    required this.toDx,
    required this.baseDy,
    required this.rise,
    required this.angleFrom,
    required this.angleTo,
    required this.exitDx,
    required this.entryDx,
    this.soundOut,
    this.soundIn,
  });

  factory fromJson(Map<String, dynamic> j) {
    final every = _pair(j['every_s'], 'every_s');
    final angle = _pair(j['angle'], 'angle');
    return LiveLeap(
      firstSeconds: _num(j['first_s'], 'first_s'),
      everyMin: every.$1,
      everyMax: every.$2,
      duration: _num(j['duration_s'], 'duration_s'),
      waterline: _num(j['waterline_y'], 'waterline_y'),
      fromDx: _num(j['from_dx'], 'from_dx'),
      toDx: _num(j['to_dx'], 'to_dx'),
      baseDy: _num(j['base_dy'], 'base_dy'),
      rise: _num(j['rise'], 'rise'),
      angleFrom: angle.$1,
      angleTo: angle.$2,
      exitDx: _num(j['exit_dx'], 'exit_dx'),
      entryDx: _num(j['entry_dx'], 'entry_dx'),
      soundOut: j['sound_out'] as String?,
      soundIn: j['sound_in'] as String?,
    );
  }

  final double firstSeconds;
  final double everyMin;
  final double everyMax;
  final double duration;

  /// The sea surface; the animal is hidden below it.
  final double waterline;
  final double fromDx;
  final double toDx;
  final double baseDy;

  /// Height of the arc: dy = baseDy - rise * u * (1 - u).
  final double rise;
  final double angleFrom;
  final double angleTo;
  final double exitDx;
  final double entryDx;
  final String? soundOut;
  final String? soundIn;

  ({Offset centre, double angle}) pose(Rect painted, double u) => (
    centre:
        painted.center +
        Offset(fromDx + (toDx - fromDx) * u, baseDy - rise * u * (1 - u)),
    angle: angleFrom + (angleTo - angleFrom) * u,
  );

  Offset exitPoint(Rect painted) =>
      Offset(painted.center.dx + exitDx, waterline);
  Offset entryPoint(Rect painted) =>
      Offset(painted.center.dx + entryDx, waterline);
}

/// How a neck's head travels over one cycle.
enum LiveNeckShape {
  /// Evenly to one side and back to the other.
  sway('sway'),

  /// Holds one side, turns, holds the other (a heron looking about).
  look('look'),

  /// Rests, then reaches out along [LiveNeck.dir] and draws back (a swan
  /// stretching to the water, a duck dabbling).
  reach('reach');

  new(this.json);

  final String json;

  static LiveNeckShape parse(String s) => values.firstWhere(
    (v) => v.json == s,
    orElse: () => throw FormatException('Unknown neck shape "$s"'),
  );
}

/// The edge of a neck layer that joins the body and stays still: the
/// bottom for a bird's neck, the top for an elephant's trunk, a side for an
/// ear.
enum LiveNeckBase {
  bottom('bottom'),
  top('top'),
  left('left'),
  right('right');

  new(this.json);

  final String json;

  static LiveNeckBase parse(String s) => values.firstWhere(
    (v) => v.json == s,
    orElse: () => throw FormatException('Unknown neck base "$s"'),
  );

  /// How far a point is from this edge of [box], 0 at the edge, 1 at the
  /// opposite one.
  double reach(Rect box, double x, double y) {
    final f = switch (this) {
      bottom => (box.bottom - y) / box.height,
      top => (y - box.top) / box.height,
      left => (x - box.left) / box.width,
      right => (box.right - x) / box.width,
    };
    return f.clamp(0.0, 1.0);
  }
}

/// How a [LiveMotion.neck] layer moves; distances are canvas pixels.
@immutable
class LiveNeck {
  const new({
    this.px = 6,
    this.periodSeconds = 9,
    this.phase = 0,
    this.shape = LiveNeckShape.sway,
    this.dir = const Offset(1, 0),
    this.root = 0.4,
    this.base = LiveNeckBase.bottom,
    this.bobPx = 0,
    this.bobPeriodSeconds = 3,
  });

  factory fromJson(Map<String, dynamic> j) {
    final period = j['period_s'] == null
        ? 9.0
        : _num(j['period_s'], 'neck.period_s');
    final bobPeriod = j['bob_period_s'] == null
        ? 3.0
        : _num(j['bob_period_s'], 'neck.bob_period_s');
    if (period <= 0 || bobPeriod <= 0) {
      throw const FormatException('neck periods must be above 0');
    }
    final root = j['root'] == null ? 0.4 : _num(j['root'], 'neck.root');
    if (root < 0 || root >= 1) {
      throw const FormatException('neck.root must be from 0 to below 1');
    }
    final dir = j['dir'] == null ? (1.0, 0.0) : _pair(j['dir'], 'neck.dir');
    final shape = j['shape'] is String
        ? LiveNeckShape.parse(j['shape'] as String)
        : j['look'] == true
        ? LiveNeckShape.look
        : LiveNeckShape.sway;
    return LiveNeck(
      px: j['px'] == null ? 6 : _num(j['px'], 'neck.px'),
      periodSeconds: period,
      phase: j['phase'] == null ? 0 : _num(j['phase'], 'neck.phase'),
      shape: shape,
      dir: Offset(dir.$1, dir.$2),
      root: root,
      base: j['base'] is String
          ? LiveNeckBase.parse(j['base'] as String)
          : LiveNeckBase.bottom,
      bobPx: j['bob_px'] == null ? 0 : _num(j['bob_px'], 'neck.bob_px'),
      bobPeriodSeconds: bobPeriod,
    );
  }

  /// How far the head travels.
  final double px;
  final double periodSeconds;

  /// Where in its cycle the neck starts, 0–1, so animals do not move together.
  final double phase;
  final LiveNeckShape shape;

  /// Which way the head travels, in canvas pixels (x right, y down): along
  /// it for a reach, along it and back the other way for a sway or a look.
  final Offset dir;

  /// The lowest part of the layer, as a fraction of its height, that stays
  /// still, so the cut where the neck meets the body never opens.
  final double root;

  /// Which edge of the layer joins the body; [root] is measured from it.
  final LiveNeckBase base;

  /// The body's bob, so the neck rides with a swimming bird; 0 on land.
  final double bobPx;
  final double bobPeriodSeconds;

  bool get look => shape == LiveNeckShape.look;
}

/// Rings that spread out on the water from a point and fade, one after
/// another (where a bird dived); canvas pixels.
@immutable
class LiveRings {
  const new({
    required this.at,
    this.radius = 60,
    this.squash = 0.28,
    this.periodSeconds = 4,
    this.count = 2,
  });

  factory fromJson(Map<String, dynamic> j) {
    final at = _pair(j['at'], 'rings.at');
    final period = j['period_s'] == null
        ? 4.0
        : _num(j['period_s'], 'rings.period_s');
    final count = j['count'] == null
        ? 2
        : _num(j['count'], 'rings.count').round();
    if (period <= 0 || count < 1) {
      throw const FormatException('rings need a period above 0 and a count');
    }
    return LiveRings(
      at: Offset(at.$1, at.$2),
      radius: j['radius'] == null ? 60 : _num(j['radius'], 'rings.radius'),
      squash: j['squash'] == null ? 0.28 : _num(j['squash'], 'rings.squash'),
      periodSeconds: period,
      count: count,
    );
  }

  final Offset at;
  final double radius;

  /// Height over width: water seen from the side.
  final double squash;
  final double periodSeconds;
  final int count;
}

/// One layer of a living picture, back to front.
@immutable
class LiveLayer {
  const new({
    required this.name,
    required this.depth,
    required this.motion,
    this.bendPx = 22,
    this.pivot = Offset.zero,
    this.bobPx = 4,
    this.bobLean = 0.04,
    this.bobPeriod = 3,
    this.neck,
    this.rings,
    this.water,
    this.leap,
  });

  factory fromJson(Map<String, dynamic> j) {
    final name = j['name'];
    if (name is! String || name.isEmpty) {
      throw const FormatException('A layer has no name');
    }
    final motion = LiveMotion.parse(j['motion'] as String? ?? '');
    final pivot = j['pivot'] == null ? null : _pair(j['pivot'], 'pivot');
    final water = j['water'] as String?;
    final leap = j['leap'];
    if (motion == LiveMotion.shoreShader && water == null) {
      throw FormatException('Layer "$name": shore_shader needs "water"');
    }
    if (motion == LiveMotion.leap && leap is! Map<String, dynamic>) {
      throw FormatException('Layer "$name": leap needs "leap"');
    }
    final bob = j['bob'];
    if (bob != null && bob is! Map<String, dynamic>) {
      throw FormatException('Layer "$name": "bob" must be an object');
    }
    final period = bob is Map<String, dynamic> && bob['period_s'] != null
        ? _num(bob['period_s'], 'bob.period_s')
        : 3.0;
    if (period <= 0) {
      throw FormatException('Layer "$name": bob.period_s must be above 0');
    }
    final neck = j['neck'];
    if (motion == LiveMotion.neck && neck is! Map<String, dynamic>) {
      throw FormatException('Layer "$name": neck needs "neck"');
    }
    final rings = j['rings'];
    if (rings != null && rings is! Map<String, dynamic>) {
      throw FormatException('Layer "$name": "rings" must be an object');
    }
    if (motion == LiveMotion.sway && pivot == null) {
      throw FormatException('Layer "$name": sway needs "pivot"');
    }
    return LiveLayer(
      name: name,
      depth: _num(j['depth'], 'depth'),
      motion: motion,
      bendPx: j['bend_px'] == null ? 22 : _num(j['bend_px'], 'bend_px'),
      pivot: pivot == null ? Offset.zero : Offset(pivot.$1, pivot.$2),
      bobPx: bob is Map<String, dynamic> && bob['px'] != null
          ? _num(bob['px'], 'bob.px')
          : 4,
      bobLean: bob is Map<String, dynamic> && bob['lean'] != null
          ? _num(bob['lean'], 'bob.lean')
          : 0.04,
      bobPeriod: period,
      neck: neck is Map<String, dynamic> ? LiveNeck.fromJson(neck) : null,
      rings: rings is Map<String, dynamic> ? LiveRings.fromJson(rings) : null,
      water: water,
      leap: leap is Map<String, dynamic> ? LiveLeap.fromJson(leap) : null,
    );
  }

  final String name;

  /// How far the layer travels with the camera: 0 still, 1 nearest.
  final double depth;
  final LiveMotion motion;

  /// How far the tips of bending plants sway, in canvas pixels.
  final double bendPx;

  /// Where swaying branches hang from, in canvas pixels.
  final Offset pivot;

  /// For [LiveMotion.bob]: how far it rises and falls (canvas pixels), how
  /// far it leans (radians) and how long one swell takes (seconds). The
  /// defaults are Rocky bay's buoy; a moored boat moves less and slower.
  final double bobPx;
  final double bobLean;
  final double bobPeriod;

  /// For [LiveMotion.neck].
  final LiveNeck? neck;

  /// Rings on the water drawn under this layer, whatever its motion.
  final LiveRings? rings;

  /// The water field image for [LiveMotion.shoreShader].
  final String? water;
  final LiveLeap? leap;
}

/// A sound now and then (a bird call), picked by [weight].
@immutable
class LiveAccent {
  const new(this.file, this.weight);

  final String file;
  final int weight;
}

/// Everything a living picture does, from its scene.json.
@immutable
class LiveSceneSpec {
  const new({
    required this.id,
    required this.layers,
    this.driftX = 0.028,
    this.driftY = 0.0053,
    this.breath = 0.0093,
    this.bgm,
    this.ambience,
    this.accents = const [],
    this.accentEveryMin = 9,
    this.accentEveryMax = 25,
    this.accentVolumeMin = 0.15,
    this.accentVolumeMax = 0.7,
    this.accentBalance = 0.7,
  });

  /// Parses scene.json (schema version 1). Throws [FormatException] when
  /// the file is not one this app can play.
  factory fromJson(Map<String, dynamic> j) {
    if (j['version'] != 1) {
      throw FormatException('Unsupported scene.json version ${j['version']}');
    }
    final id = j['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('scene.json has no id');
    }
    final rawLayers = j['layers'];
    if (rawLayers is! List || rawLayers.isEmpty) {
      throw const FormatException('scene.json has no layers');
    }
    final layers = [
      for (final l in rawLayers) LiveLayer.fromJson(l as Map<String, dynamic>),
    ];
    if (layers.map((l) => l.name).toSet().length != layers.length) {
      throw const FormatException('scene.json repeats a layer name');
    }
    final camera = (j['camera'] as Map<String, dynamic>?) ?? const {};
    final audio = (j['audio'] as Map<String, dynamic>?) ?? const {};
    final every = audio['accent_every_s'] == null
        ? (9.0, 25.0)
        : _pair(audio['accent_every_s'], 'accent_every_s');
    final volume = audio['accent_volume'] == null
        ? (0.15, 0.7)
        : _pair(audio['accent_volume'], 'accent_volume');
    return LiveSceneSpec(
      id: id,
      layers: List.unmodifiable(layers),
      driftX: _num(camera['drift_x'] ?? 0.028, 'drift_x'),
      driftY: _num(camera['drift_y'] ?? 0.0053, 'drift_y'),
      breath: _num(camera['breath'] ?? 0.0093, 'breath'),
      bgm: audio['bgm'] as String?,
      ambience: audio['ambience'] as String?,
      accents: List.unmodifiable([
        for (final a in (audio['accents'] as List?) ?? const [])
          LiveAccent(
            (a as Map<String, dynamic>)['file'] as String,
            (a['weight'] as num? ?? 1).toInt(),
          ),
      ]),
      accentEveryMin: every.$1,
      accentEveryMax: every.$2,
      accentVolumeMin: volume.$1,
      accentVolumeMax: volume.$2,
      accentBalance: _num(audio['accent_balance'] ?? 0.7, 'accent_balance'),
    );
  }

  final String id;
  final List<LiveLayer> layers;

  /// Camera drift sideways and up, as a fraction of the screen.
  final double driftX;
  final double driftY;

  /// Extra zoom of the nearest layer at the top of each breath.
  final double breath;
  final String? bgm;
  final String? ambience;
  final List<LiveAccent> accents;
  final double accentEveryMin;
  final double accentEveryMax;
  final double accentVolumeMin;
  final double accentVolumeMax;
  final double accentBalance;

  /// The leaping layer, if the picture has one.
  LiveLayer? get leaper {
    for (final l in layers) {
      if (l.motion == LiveMotion.leap) return l;
    }
    return null;
  }
}

/// The bundled folder of a living picture.
String liveSceneDir(String sceneId) => 'assets/live/$sceneId';

/// The scene ids that have a bundled scene.json among [assets].
Set<String> liveSceneIdsIn(Iterable<String> assets) {
  final pattern = RegExp(r'^assets/live/([a-z0-9-]+)/scene\.json$');
  return {
    for (final a in assets)
      if (pattern.firstMatch(a) case final m?) m.group(1)!,
  };
}

/// Living pictures bundled with the app, read once from the asset
/// manifest at start-up.
abstract final class LiveSceneCatalog {
  static Set<String> _ids = const {};

  /// Scene ids with a living picture.
  static Set<String> get ids => _ids;

  /// Reads the asset manifest. Leaves the catalog empty if it cannot.
  static Future<void> load([AssetBundle? bundle]) async {
    final manifest = await AssetManifest.loadFromAssetBundle(
      bundle ?? rootBundle,
    );
    _ids = liveSceneIdsIn(manifest.listAssets());
  }

  @visibleForTesting
  static set ids(Set<String> value) => _ids = value;
}

double _num(Object? v, String field) {
  if (v is num) return v.toDouble();
  throw FormatException('"$field" is not a number');
}

(double, double) _pair(Object? v, String field) {
  if (v is List && v.length == 2 && v.every((e) => e is num)) {
    return ((v[0] as num).toDouble(), (v[1] as num).toDouble());
  }
  throw FormatException('"$field" is not a pair of numbers');
}
